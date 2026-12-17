package app.riff.guitar.audio

import app.riff.guitar.music.Arranger
import app.riff.guitar.music.Chord
import app.riff.guitar.music.ChordQuality
import app.riff.guitar.music.MusicalKey
import app.riff.guitar.music.Notation
import java.io.File
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.ln1p
import kotlin.math.log2
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

data class ChordSegment(val chord: Chord, val start: Double, val end: Double)

data class ChordSection(val name: String, val chords: List<Chord>)

data class SongAnalysis(
    val key: MusicalKey,
    val tempo: Double,
    val segments: List<ChordSegment>,
    val chords: List<Chord>,
    val duration: Double,
    val sections: List<ChordSection> = emptyList(),
    val isVerified: Boolean = false,
    val capo: Int = 0
)

object SongAnalyzer {
    private class Features(
        val treble: List<FloatArray>,
        val bass: List<FloatArray>,
        val levels: FloatArray,
        val profile: FloatArray,
        val hop: Double,
        val offset: Double
    )

    private class Peak(val bin: Double, val magnitude: Float)

    private class Run(var state: Int, var start: Int, var end: Int)

    private val majorProfile = floatArrayOf(6.35f, 2.23f, 3.48f, 2.33f, 4.38f, 4.09f, 2.52f, 5.19f, 2.39f, 3.66f, 2.29f, 2.88f)
    private val minorProfile = floatArrayOf(6.33f, 2.68f, 3.52f, 5.38f, 2.60f, 3.53f, 2.54f, 4.75f, 3.98f, 2.69f, 3.34f, 3.17f)

    private val candidates: List<Chord> = (0 until 12).flatMap {
        listOf(Chord(it, ChordQuality.MAJOR), Chord(it, ChordQuality.MINOR))
    }

    private val templates: List<FloatArray> = candidates.map { chord ->
        val template = FloatArray(12)
        chord.quality.intervals.forEach { template[Notation.pitchClass(chord.root + it)] = 1f }
        unitLength(template)
    }

    fun analyze(file: File): SongAnalysis {
        val (signal, sampleRate) = loadMono(file)
        check(signal.size > (sampleRate * 4).toInt()) { "Too short" }

        val features = extractFeatures(signal, sampleRate)
        check(features.treble.isNotEmpty()) { "Too short" }
        check((features.levels.maxOrNull() ?: 0f) > 0.001f) { "Silent" }

        val firstPass = decode(features, FloatArray(candidates.size))
        check(firstPass.any { it != null }) { "Silent" }
        val key = detectKey(features, firstPass)
        val diatonic = key.diatonicChords.toSet()
        val bonus = FloatArray(candidates.size) { if (candidates[it] in diatonic) 0.6f else 0f }
        val path = decode(features, bonus)

        val duration = signal.size / sampleRate
        val segments = segmentize(path, features, duration)
        val tempo = estimateTempo(signal, sampleRate)
        val chords = Arranger.uniqueOrdered(segments.map { it.chord })
        return SongAnalysis(key, tempo, segments, chords, duration)
    }

    private fun loadMono(file: File): Pair<FloatArray, Double> {
        val (mono, rate) = AudioDecoder.decodeMono(file)
        val factor = max(1, rate / 11025)
        if (factor <= 1) return mono to rate.toDouble()
        val taps = 63
        check(mono.size > taps * 2) { "Too short" }
        val filter = lowpassFilter(taps, 0.45 / factor)
        val count = (mono.size - taps) / factor + 1
        val reduced = FloatArray(count)
        for (index in 0 until count) {
            val base = index * factor
            var sum = 0f
            for (tap in 0 until taps) {
                sum += mono[base + tap] * filter[tap]
            }
            reduced[index] = sum
        }
        return reduced to rate.toDouble() / factor
    }

    private fun lowpassFilter(taps: Int, cutoff: Double): FloatArray {
        val middle = (taps - 1) / 2.0
        val values = DoubleArray(taps) { index ->
            val x = 2 * cutoff * (index - middle)
            val sinc = if (x == 0.0) 1.0 else sin(PI * x) / (PI * x)
            val phase = 2 * PI * index / (taps - 1)
            val window = 0.42 - 0.5 * cos(phase) + 0.08 * cos(2 * phase)
            2 * cutoff * sinc * window
        }
        val sum = values.sum()
        return FloatArray(taps) { (values[it] / sum).toFloat() }
    }

    private fun extractFeatures(signal: FloatArray, sampleRate: Double): Features {
        val size = 8192
        val hop = 1024
        val analyzer = SpectrumAnalyzer(size)
        val binHz = sampleRate / size

        val spectra = ArrayList<FloatArray>()
        val levels = ArrayList<Float>()
        var start = 0
        while (start + size <= signal.size) {
            spectra.add(analyzer.magnitudes(signal, start))
            var energy = 0.0
            for (index in start until start + size) {
                energy += signal[index] * signal[index]
            }
            levels.add(sqrt(energy / size).toFloat())
            start += hop
        }

        val tuning = estimateTuning(spectra, binHz)
        var treble = ArrayList<FloatArray>()
        var bass = ArrayList<FloatArray>()
        for (magnitudes in spectra) {
            val trebleFrame = FloatArray(12)
            val bassFrame = FloatArray(12)
            val top = magnitudes.maxOrNull() ?: 0f
            if (top > 0f) {
                for (peak in findPeaks(magnitudes, (50 / binHz).toInt(), (2000 / binHz).toInt(), top * 0.02f)) {
                    val frequency = peak.bin * binHz
                    val midi = 69 + 12 * log2(frequency / 440) - tuning
                    val nearest = Math.round(midi).toDouble()
                    val deviation = abs(midi - nearest)
                    if (deviation > 0.4) continue
                    val shaping = cos(PI * deviation)
                    val weight = (ln1p(10.0 * peak.magnitude / top) * shaping * shaping).toFloat()
                    val pitchClass = Notation.pitchClass(nearest.toInt())
                    if (frequency < 250) bassFrame[pitchClass] += weight
                    if (frequency >= 100) trebleFrame[pitchClass] += weight
                }
            }
            treble.add(trebleFrame)
            bass.add(bassFrame)
        }

        treble = medianFilter(treble, 3)
        bass = medianFilter(bass, 3)

        val profile = FloatArray(12)
        for (index in treble.indices) {
            for (pitch in 0 until 12) {
                profile[pitch] += treble[index][pitch] + bass[index][pitch]
            }
        }

        return Features(
            treble.map { unitLength(it) },
            bass.map { unitMaximum(it) },
            levels.toFloatArray(),
            profile,
            hop / sampleRate,
            (size - hop) / 2.0 / sampleRate
        )
    }

    private fun findPeaks(magnitudes: FloatArray, lower: Int, upper: Int, threshold: Float): List<Peak> {
        val first = max(2, lower)
        val last = min(magnitudes.size - 2, upper)
        if (last <= first) return emptyList()
        val peaks = ArrayList<Peak>()
        for (bin in first until last) {
            val value = magnitudes[bin]
            if (value <= threshold || value <= magnitudes[bin - 1] || value < magnitudes[bin + 1] ||
                value <= magnitudes[bin - 2] || value < magnitudes[bin + 2]
            ) continue
            val left = ln(magnitudes[bin - 1] + 1e-12)
            val center = ln(value + 1e-12)
            val right = ln(magnitudes[bin + 1] + 1e-12)
            val denominator = left - 2 * center + right
            val shift = if (abs(denominator) > 1e-12) 0.5 * (left - right) / denominator else 0.0
            peaks.add(Peak(bin + shift.coerceIn(-0.5, 0.5), value))
        }
        return peaks
    }

    private fun estimateTuning(spectra: List<FloatArray>, binHz: Double): Double {
        var x = 0.0
        var y = 0.0
        for (magnitudes in spectra) {
            val top = magnitudes.maxOrNull() ?: 0f
            if (top <= 0f) continue
            for (peak in findPeaks(magnitudes, (100 / binHz).toInt(), (2000 / binHz).toInt(), top * 0.05f)) {
                val midi = 69 + 12 * log2(peak.bin * binHz / 440)
                val deviation = midi - Math.round(midi)
                x += peak.magnitude * cos(2 * PI * deviation)
                y += peak.magnitude * sin(2 * PI * deviation)
            }
        }
        if (x == 0.0 && y == 0.0) return 0.0
        return atan2(y, x) / (2 * PI)
    }

    private fun medianFilter(frames: List<FloatArray>, radius: Int): ArrayList<FloatArray> {
        val result = ArrayList<FloatArray>(frames.size)
        val window = FloatArray(radius * 2 + 1)
        for (index in frames.indices) {
            val lower = max(0, index - radius)
            val upper = min(frames.size - 1, index + radius)
            val count = upper - lower + 1
            val frame = FloatArray(12)
            for (pitch in 0 until 12) {
                for (position in lower..upper) {
                    window[position - lower] = frames[position][pitch]
                }
                window.sort(0, count)
                frame[pitch] = if (count % 2 == 1) window[count / 2] else (window[count / 2 - 1] + window[count / 2]) / 2
            }
            result.add(frame)
        }
        return result
    }

    private fun decode(features: Features, bonus: FloatArray): List<Int?> {
        val chordCount = candidates.size
        val stateCount = chordCount + 1
        val frameCount = features.treble.size
        if (frameCount == 0) return emptyList()
        val gate = (features.levels.maxOrNull() ?: 0f) * 0.05f

        fun emission(frame: Int): FloatArray {
            val values = FloatArray(stateCount)
            if (features.levels[frame] < gate) {
                values[chordCount] = 3f
                return values
            }
            for (state in 0 until chordCount) {
                val similarity = dot(features.treble[frame], templates[state])
                val root = features.bass[frame][candidates[state].root]
                values[state] = 12 * (similarity + 0.3f * root) + bonus[state]
            }
            values[chordCount] = 12 * 0.55f
            return values
        }

        var scores = emission(0)
        val pointers = ArrayList<IntArray>()
        for (frame in 1 until frameCount) {
            val values = emission(frame)
            var best = 0
            for (state in 1 until stateCount) {
                if (scores[state] > scores[best]) best = state
            }
            val change = scores[best] - 6
            val next = FloatArray(stateCount)
            val back = IntArray(stateCount)
            for (state in 0 until stateCount) {
                if (scores[state] >= change) {
                    next[state] = scores[state] + values[state]
                    back[state] = state
                } else {
                    next[state] = change + values[state]
                    back[state] = best
                }
            }
            scores = next
            pointers.add(back)
        }

        var state = 0
        for (candidate in 1 until stateCount) {
            if (scores[candidate] > scores[state]) state = candidate
        }
        val path = IntArray(frameCount)
        path[frameCount - 1] = state
        for (frame in pointers.size - 1 downTo 0) {
            state = pointers[frame][state]
            path[frame] = state
        }

        var last: Int? = path.firstOrNull { it < chordCount }
        return path.map { value ->
            if (value < chordCount) last = value
            last
        }
    }

    private fun runs(path: List<Int?>, hop: Double): List<Run> {
        val runs = ArrayList<Run>()
        path.forEachIndexed { index, value ->
            if (value == null) return@forEachIndexed
            val previous = runs.lastOrNull()
            if (previous != null && previous.state == value) {
                previous.end = index + 1
            } else {
                runs.add(Run(value, index, index + 1))
            }
        }
        val merged = ArrayList<Run>()
        for (run in runs) {
            val length = (run.end - run.start) * hop
            val previous = merged.lastOrNull()
            if (length < 0.6 && previous != null) {
                previous.end = run.end
                continue
            }
            if (previous != null && previous.state == run.state) {
                previous.end = run.end
                continue
            }
            merged.add(Run(run.state, run.start, run.end))
        }
        return merged
    }

    private fun detectKey(features: Features, path: List<Int?>): MusicalKey {
        val durations = DoubleArray(candidates.size)
        path.forEach { if (it != null) durations[it] += 1.0 }
        val total = max(1.0, durations.sum())
        val order = runs(path, features.hop).map { it.state }
        val transitions = order.zipWithNext()

        fun index(root: Int, minor: Boolean) = Notation.pitchClass(root) * 2 + if (minor) 1 else 0

        var best = MusicalKey(0, false)
        var bestScore = Double.NEGATIVE_INFINITY
        for (tonic in 0 until 12) {
            for (isMinor in listOf(false, true)) {
                val key = MusicalKey(tonic, isMinor)
                val diatonic = key.diatonicChords.toSet()
                val tonicIndex = index(tonic, isMinor)

                var fit = 0.0
                candidates.forEachIndexed { position, chord -> if (chord in diatonic) fit += durations[position] }
                fit /= total

                val tonicShare = durations[tonicIndex] / total
                val profile = if (isMinor) minorProfile else majorProfile
                val rotated = FloatArray(12) { profile[Notation.pitchClass(it - tonic)] }
                val fitToProfile = correlation(features.profile, rotated).toDouble()

                val sources = if (isMinor) {
                    setOf(index(tonic + 7, false), index(tonic + 7, true), index(tonic + 10, false), index(tonic + 5, true))
                } else {
                    setOf(index(tonic + 7, false), index(tonic + 5, false))
                }
                val resolutions = transitions.count { it.second == tonicIndex && it.first in sources }
                val cadences = resolutions.toDouble() / max(1, transitions.size)

                var edges = 0.0
                if (order.firstOrNull() == tonicIndex) edges += 0.15
                if (order.lastOrNull() == tonicIndex) edges += 0.1

                val score = fit + 0.5 * tonicShare + 0.3 * fitToProfile + 0.8 * cadences + edges
                if (score > bestScore) {
                    bestScore = score
                    best = key
                }
            }
        }
        return best
    }

    private fun segmentize(path: List<Int?>, features: Features, duration: Double): List<ChordSegment> {
        val merged = runs(path, features.hop)
        return merged.mapIndexed { position, run ->
            val start = if (position == 0) 0.0 else run.start * features.hop + features.offset
            val end = if (position == merged.size - 1) duration else run.end * features.hop + features.offset
            ChordSegment(candidates[run.state], start, end)
        }
    }

    private fun estimateTempo(signal: FloatArray, sampleRate: Double): Double {
        val size = 1024
        val hop = 128
        val analyzer = SpectrumAnalyzer(size)
        var previous = FloatArray(size / 2)
        val envelope = FloatBuffer()
        var start = 0
        while (start + size <= signal.size) {
            val magnitudes = analyzer.magnitudes(signal, start)
            for (bin in magnitudes.indices) magnitudes[bin] = ln1p(10 * magnitudes[bin])
            var flux = 0f
            for (bin in 1 until magnitudes.size) {
                val rise = magnitudes[bin] - previous[bin]
                if (rise > 0) flux += rise
            }
            envelope.add(flux)
            previous = magnitudes
            start += hop
        }
        val values = envelope.toArray()
        if (values.size <= 256) return 0.0
        values[0] = 0f

        val radius = 16
        val smoothed = FloatArray(values.size)
        for (index in values.indices) {
            val lower = max(0, index - radius)
            val upper = min(values.size - 1, index + radius)
            var sum = 0f
            for (position in lower..upper) sum += values[position]
            smoothed[index] = max(0f, values[index] - sum / (upper - lower + 1))
        }

        val frameRate = sampleRate / hop
        val minLag = max(1, (frameRate * 60 / 200).toInt())
        val maxLag = min(smoothed.size / 2, (frameRate * 60 / 60).toInt())
        if (maxLag <= minLag + 2) return 0.0

        val scores = DoubleArray(maxLag + 2)
        for (lag in minLag..(maxLag + 1)) {
            var value = 0.0
            for (index in 0 until smoothed.size - lag) value += smoothed[index] * smoothed[index + lag]
            val bpm = 60 * frameRate / lag
            val weight = exp(-0.5 * (log2(bpm / 115) / 0.85).pow(2))
            scores[lag] = value * weight
        }

        var bestLag = minLag
        for (lag in minLag..maxLag) if (scores[lag] > scores[bestLag]) bestLag = lag
        var refined = bestLag.toDouble()
        if (bestLag in (minLag + 1) until maxLag) {
            val left = scores[bestLag - 1]
            val center = scores[bestLag]
            val right = scores[bestLag + 1]
            val denominator = left - 2 * center + right
            if (abs(denominator) > 1e-12) refined += (0.5 * (left - right) / denominator).coerceIn(-0.5, 0.5)
        }
        return (60 * frameRate / refined).roundToInt().toDouble()
    }

    private fun unitLength(vector: FloatArray): FloatArray {
        val length = sqrt(vector.fold(0f) { sum, value -> sum + value * value })
        return if (length > 0) FloatArray(vector.size) { vector[it] / length } else vector
    }

    private fun unitMaximum(vector: FloatArray): FloatArray {
        val top = vector.maxOrNull() ?: 0f
        return if (top > 0) FloatArray(vector.size) { vector[it] / top } else vector
    }

    private fun dot(lhs: FloatArray, rhs: FloatArray): Float {
        var sum = 0f
        for (index in 0 until min(lhs.size, rhs.size)) sum += lhs[index] * rhs[index]
        return sum
    }

    private fun correlation(lhs: FloatArray, rhs: FloatArray): Float {
        val meanLeft = lhs.average().toFloat()
        val meanRight = rhs.average().toFloat()
        var numerator = 0f
        var left = 0f
        var right = 0f
        for (index in 0 until min(lhs.size, rhs.size)) {
            val x = lhs[index] - meanLeft
            val y = rhs[index] - meanRight
            numerator += x * y
            left += x * x
            right += y * y
        }
        val denominator = sqrt(left * right)
        return if (denominator > 0) numerator / denominator else 0f
    }
}
