package app.riff.guitar.audio

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.File
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin

class SpectrumAnalyzer(val size: Int) {
    private val half = size / 2
    private val window = FloatArray(size) { (0.5 - 0.5 * cos(2.0 * PI * it / size)).toFloat() }
    private val cosTable = DoubleArray(half) { cos(2.0 * PI * it / size) }
    private val sinTable = DoubleArray(half) { sin(2.0 * PI * it / size) }
    private val reversed = IntArray(size).also { table ->
        val bits = Integer.numberOfTrailingZeros(size)
        for (index in 0 until size) {
            table[index] = Integer.reverse(index) ushr (32 - bits)
        }
    }
    private val real = DoubleArray(size)
    private val imaginary = DoubleArray(size)

    fun magnitudes(signal: FloatArray, start: Int): FloatArray {
        for (index in 0 until size) {
            val position = start + index
            val value = if (position < signal.size) signal[position] * window[index] else 0f
            real[reversed[index]] = value.toDouble()
            imaginary[reversed[index]] = 0.0
        }
        var length = 2
        while (length <= size) {
            val halfLength = length / 2
            val step = size / length
            var block = 0
            while (block < size) {
                for (k in 0 until halfLength) {
                    val c = cosTable[k * step]
                    val s = -sinTable[k * step]
                    val a = block + k
                    val b = a + halfLength
                    val tr = real[b] * c - imaginary[b] * s
                    val ti = real[b] * s + imaginary[b] * c
                    real[b] = real[a] - tr
                    imaginary[b] = imaginary[a] - ti
                    real[a] += tr
                    imaginary[a] += ti
                }
                block += length
            }
            length *= 2
        }
        return FloatArray(half) { if (it == 0) 0f else hypot(real[it], imaginary[it]).toFloat() }
    }
}

class FloatBuffer(initial: Int = 1 shl 16) {
    private var data = FloatArray(initial)
    var size = 0
        private set

    fun add(value: Float) {
        if (size == data.size) data = data.copyOf(data.size * 2)
        data[size++] = value
    }

    fun toArray(): FloatArray = data.copyOf(size)
}

object AudioDecoder {
    fun decodeMono(file: File): Pair<FloatArray, Int> {
        val extractor = MediaExtractor()
        extractor.setDataSource(file.absolutePath)
        var trackIndex = -1
        var format: MediaFormat? = null
        for (index in 0 until extractor.trackCount) {
            val candidate = extractor.getTrackFormat(index)
            if (candidate.getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true) {
                trackIndex = index
                format = candidate
                break
            }
        }
        if (trackIndex < 0 || format == null) {
            extractor.release()
            throw IllegalStateException("No audio track")
        }
        extractor.selectTrack(trackIndex)
        val mime = format.getString(MediaFormat.KEY_MIME) ?: throw IllegalStateException("No mime type")
        var sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val codec = MediaCodec.createDecoderByType(mime)
        codec.configure(format, null, null, 0)
        codec.start()

        val samples = FloatBuffer()
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var outputDone = false
        var idle = 0
        try {
            while (!outputDone && idle < 500) {
                if (!inputDone) {
                    val inputIndex = codec.dequeueInputBuffer(10_000)
                    if (inputIndex >= 0) {
                        val buffer = codec.getInputBuffer(inputIndex)
                        val read = if (buffer != null) extractor.readSampleData(buffer, 0) else -1
                        if (read < 0) {
                            codec.queueInputBuffer(inputIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(inputIndex, 0, read, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }
                val outputIndex = codec.dequeueOutputBuffer(info, 10_000)
                when {
                    outputIndex >= 0 -> {
                        idle = 0
                        val buffer = codec.getOutputBuffer(outputIndex)
                        if (buffer != null && info.size > 0) {
                            buffer.position(info.offset)
                            buffer.limit(info.offset + info.size)
                            val shorts = buffer.order(ByteOrder.nativeOrder()).asShortBuffer()
                            val frames = shorts.remaining() / channels
                            for (frame in 0 until frames) {
                                var sum = 0f
                                for (channel in 0 until channels) {
                                    sum += shorts.get(frame * channels + channel)
                                }
                                samples.add(sum / channels / 32768f)
                            }
                        }
                        codec.releaseOutputBuffer(outputIndex, false)
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) outputDone = true
                    }
                    outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val changed = codec.outputFormat
                        sampleRate = changed.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        channels = changed.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    }
                    else -> idle++
                }
            }
        } finally {
            codec.stop()
            codec.release()
            extractor.release()
        }
        return samples.toArray() to sampleRate
    }
}
