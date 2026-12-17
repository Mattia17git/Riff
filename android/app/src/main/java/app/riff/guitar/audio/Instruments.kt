package app.riff.guitar.audio

import android.annotation.SuppressLint
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import app.riff.guitar.music.Pitch
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.random.Random

data class PitchEstimate(val frequency: Double, val clarity: Double, val level: Float)

class PitchDetector(private val size: Int) {
    private val difference = FloatArray(size / 2 + 2)

    fun estimate(samples: FloatArray, sampleRate: Int, minimum: Double = 55.0, maximum: Double = 1400.0): PitchEstimate? {
        val window = size / 2
        var energy = 0.0
        for (value in samples) energy += value * value
        val level = sqrt(energy / size).toFloat()
        if (level <= 0.004f) return null

        val tauMin = max(2, (sampleRate / maximum).toInt())
        val tauMax = min(window - 2, (sampleRate / minimum).toInt())
        if (tauMax <= tauMin + 2) return null

        var runningSum = 0f
        difference[0] = 1f
        for (tau in 1..(tauMax + 1)) {
            var sum = 0f
            for (index in 0 until window) {
                val delta = samples[index] - samples[index + tau]
                sum += delta * delta
            }
            runningSum += sum
            difference[tau] = if (runningSum > 0) sum * tau / runningSum else 1f
        }

        var chosen = -1
        var tau = tauMin
        while (tau <= tauMax) {
            if (difference[tau] < 0.15f) {
                while (tau + 1 <= tauMax && difference[tau + 1] < difference[tau]) tau++
                chosen = tau
                break
            }
            tau++
        }
        if (chosen < 0) {
            var best = tauMin
            for (candidate in tauMin..tauMax) if (difference[candidate] < difference[best]) best = candidate
            if (difference[best] >= 0.3f) return null
            chosen = best
        }

        val previous = difference[chosen - 1]
        val current = difference[chosen]
        val next = difference[chosen + 1]
        val denominator = previous - 2 * current + next
        val shift = if (abs(denominator) > 1e-9f) 0.5f * (previous - next) / denominator else 0f
        val refined = chosen + shift.coerceIn(-1f, 1f)
        if (refined <= 0f) return null
        return PitchEstimate(sampleRate / refined.toDouble(), (1 - current).toDouble(), level)
    }
}

class TunerEngine(private val onEstimate: (PitchEstimate?) -> Unit) {
    private val handler = Handler(Looper.getMainLooper())
    private val sampleRate = 44100
    @Volatile private var running = false
    private var worker: Thread? = null

    @SuppressLint("MissingPermission")
    fun start(): Boolean {
        if (running) return true
        val minimum = AudioRecord.getMinBufferSize(sampleRate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        if (minimum <= 0) return false
        val record = try {
            AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, sampleRate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, max(minimum, 8192))
        } catch (error: Exception) {
            return false
        }
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            return false
        }
        running = true
        record.startRecording()
        worker = thread(name = "riff-tuner") {
            val detector = PitchDetector(4096)
            val window = FloatArray(4096)
            val chunk = ShortArray(2048)
            while (running) {
                val read = record.read(chunk, 0, chunk.size)
                if (read <= 0) continue
                System.arraycopy(window, read, window, 0, window.size - read)
                for (index in 0 until read) {
                    window[window.size - read + index] = chunk[index] / 32768f
                }
                val estimate = detector.estimate(window, sampleRate)
                handler.post { if (running) onEstimate(estimate) }
            }
            record.stop()
            record.release()
        }
        return true
    }

    fun stop() {
        running = false
        worker = null
    }

    fun playReference(frequency: Double) {
        SoundBoard.play(PluckRenderer.render(listOf(frequency), 0.0))
    }
}

object PluckRenderer {
    const val SAMPLE_RATE = 44100

    fun render(frequencies: List<Double>, spread: Double, seconds: Double = 3.0): FloatArray {
        val voiceLength = (SAMPLE_RATE * seconds).toInt()
        val total = voiceLength + (SAMPLE_RATE * spread * frequencies.size).toInt() + 1
        val output = FloatArray(total)
        frequencies.forEachIndexed { index, frequency ->
            renderVoice(frequency, output, (index * spread * SAMPLE_RATE).toInt(), voiceLength)
        }
        for (index in output.indices) output[index] = output[index].coerceIn(-1f, 1f)
        return output
    }

    private fun renderVoice(frequency: Double, output: FloatArray, offset: Int, samples: Int) {
        if (frequency <= 20) return
        val period = SAMPLE_RATE / frequency
        val length = max(2, (period - 0.6).toInt())
        val fraction = (period - 0.5 - length).toFloat()
        val coefficient = (1 - fraction) / (1 + fraction)
        val buffer = FloatArray(length)
        var smoothed = 0f
        for (index in 0 until length) {
            smoothed = smoothed * 0.35f + (Random.nextFloat() * 2 - 1) * 0.65f
            buffer[index] = smoothed
        }
        val damping = if (frequency < 160) 0.998f else 0.9965f
        val gain = if (frequency < 160) 0.95f else 0.8f
        var position = 0
        var lastInput = 0f
        var lastOutput = 0f
        for (step in 0 until samples) {
            val target = offset + step
            if (target >= output.size) break
            val current = buffer[position]
            val nextIndex = if (position + 1 == length) 0 else position + 1
            val averaged = damping * 0.5f * (current + buffer[nextIndex])
            val tuned = coefficient * averaged + lastInput - coefficient * lastOutput
            lastInput = averaged
            lastOutput = tuned
            buffer[position] = tuned
            position = nextIndex
            val remaining = samples - step
            val fade = if (remaining < 2048) remaining / 2048f else 1f
            output[target] += current * gain * fade * 0.32f
        }
    }
}

object SoundBoard {
    private var track: AudioTrack? = null

    @Synchronized
    fun play(samples: FloatArray) {
        val pcm = ShortArray(samples.size) { (samples[it] * 32767).toInt().toShort() }
        track?.let { runCatching { it.stop() }; it.release() }
        val newTrack = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(PluckRenderer.SAMPLE_RATE)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(pcm.size * 2)
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()
        newTrack.write(pcm, 0, pcm.size)
        newTrack.play()
        track = newTrack
    }

    fun strum(midiNotes: List<Int>, reference: Double, spread: Double = 0.035) {
        thread(name = "riff-strum") {
            val frequencies = midiNotes.map { Pitch.frequency(it.toDouble(), reference) }
            play(PluckRenderer.render(frequencies, spread))
        }
    }
}

class MetronomeEngine(private val onBeat: (Int) -> Unit) {
    @Volatile var tempo: Double = 100.0
    @Volatile var beatsPerBar: Int = 4
    @Volatile private var running = false
    private val handler = Handler(Looper.getMainLooper())

    val isRunning: Boolean get() = running

    fun start() {
        if (running) return
        running = true
        thread(name = "riff-metronome", priority = Thread.MAX_PRIORITY) {
            val rate = 44100
            val minimum = AudioTrack.getMinBufferSize(rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT)
            val track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(rate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(max(minimum, 4096))
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
            track.play()
            val chunk = ShortArray(256)
            var untilBeat = 0
            var beatIndex = 0
            var clickLeft = 0
            var clickLength = 1
            var phase = 0.0
            var frequency = 1000.0
            while (running) {
                val samplesPerBeat = max(1, (rate * 60 / tempo.coerceIn(30.0, 300.0)).toInt())
                val bar = max(1, beatsPerBar)
                for (index in chunk.indices) {
                    if (untilBeat <= 0) {
                        val beat = beatIndex % bar
                        frequency = if (beat == 0) 1760.0 else 1100.0
                        clickLength = (rate * if (beat == 0) 0.045 else 0.03).toInt()
                        clickLeft = clickLength
                        phase = 0.0
                        beatIndex = beat + 1
                        untilBeat = samplesPerBeat
                        handler.post { onBeat(beat) }
                    }
                    untilBeat--
                    var sample = 0.0
                    if (clickLeft > 0) {
                        val progress = (clickLength - clickLeft).toDouble() / clickLength
                        sample = sin(phase) * (1 - progress).pow(3) * 0.85
                        phase += 2 * PI * frequency / rate
                        clickLeft--
                    }
                    chunk[index] = (sample * 32767).toInt().toShort()
                }
                track.write(chunk, 0, chunk.size)
            }
            track.stop()
            track.release()
        }
    }

    fun stop() {
        running = false
    }
}

class PreviewPlayer {
    var isPlaying by mutableStateOf(false)
        private set
    var position by mutableDoubleStateOf(0.0)
        private set
    var duration by mutableDoubleStateOf(30.0)
        private set
    var loadedUrl by mutableStateOf<String?>(null)
        private set

    private var player: MediaPlayer? = null
    private var prepared = false

    val progress: Float get() = if (duration > 0) (position / duration).coerceIn(0.0, 1.0).toFloat() else 0f

    fun toggle(url: String) {
        if (isPlaying && loadedUrl == url) pause() else play(url)
    }

    fun play(url: String, from: Double? = null) {
        if (loadedUrl != url) {
            load(url, from)
            return
        }
        if (from != null) seek(from)
        if (prepared) {
            player?.start()
            isPlaying = true
        }
    }

    fun pause() {
        if (prepared) player?.pause()
        isPlaying = false
    }

    fun seek(seconds: Double) {
        if (prepared) player?.seekTo((seconds * 1000).toInt())
        position = seconds
    }

    fun tick() {
        val current = player ?: return
        if (prepared && isPlaying) position = current.currentPosition / 1000.0
    }

    fun release() {
        player?.release()
        player = null
        prepared = false
        isPlaying = false
        loadedUrl = null
        position = 0.0
    }

    private fun load(url: String, from: Double?) {
        release()
        val media = MediaPlayer()
        media.setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
        )
        media.setOnPreparedListener {
            prepared = true
            if (it.duration > 0) duration = it.duration / 1000.0
            if (from != null) it.seekTo((from * 1000).toInt())
            it.start()
            isPlaying = true
        }
        media.setOnCompletionListener {
            isPlaying = false
            position = 0.0
            it.seekTo(0)
        }
        media.setOnErrorListener { _, _, _ ->
            isPlaying = false
            true
        }
        try {
            media.setDataSource(url)
            media.prepareAsync()
        } catch (error: Exception) {
            media.release()
            return
        }
        player = media
        loadedUrl = url
    }
}
