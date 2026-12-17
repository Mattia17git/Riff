import AVFoundation
import Accelerate

struct ChordSegment: Identifiable, Hashable {
    let chord: Chord
    let start: Double
    let end: Double

    var id: Double { start }
}

struct SongAnalysis {
    let key: MusicalKey
    let tempo: Double
    let segments: [ChordSegment]
    let chords: [Chord]
    let duration: Double
    var sections: [ChordSection] = []
    var isVerified = false
    var capo = 0
}

enum AnalysisError: Error {
    case unreadable
    case tooShort
    case silent
}

enum SongAnalyzer {
    private struct Features {
        let treble: [[Float]]
        let bass: [[Float]]
        let levels: [Float]
        let profile: [Float]
        let hop: Double
        let offset: Double
    }

    private struct Peak {
        let bin: Double
        let magnitude: Float
    }

    private struct Run {
        var state: Int
        var start: Int
        var end: Int
    }

    private static let majorProfile: [Float] = [6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88]
    private static let minorProfile: [Float] = [6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17]

    private static let candidates: [Chord] = (0..<12).flatMap { root in
        [Chord(root: root, quality: .major), Chord(root: root, quality: .minor)]
    }

    private static let templates: [[Float]] = candidates.map { chord in
        var template = [Float](repeating: 0, count: 12)
        for interval in chord.quality.intervals {
            template[Notation.pitchClass(chord.root + interval)] = 1
        }
        return unitLength(template)
    }

    static func analyze(fileURL: URL) throws -> SongAnalysis {
        let (signal, sampleRate) = try loadMono(fileURL)
        guard signal.count > Int(sampleRate * 4) else { throw AnalysisError.tooShort }

        let features = extractFeatures(signal, sampleRate: sampleRate)
        guard !features.treble.isEmpty else { throw AnalysisError.tooShort }
        guard (features.levels.max() ?? 0) > 0.001 else { throw AnalysisError.silent }

        let firstPass = decode(features, bonus: [Float](repeating: 0, count: candidates.count))
        guard firstPass.contains(where: { $0 != nil }) else { throw AnalysisError.silent }
        let key = detectKey(features, path: firstPass)
        let diatonic = Set(key.diatonicChords)
        let bonus = candidates.map { diatonic.contains($0) ? Float(0.6) : 0 }
        let path = decode(features, bonus: bonus)

        let duration = Double(signal.count) / sampleRate
        let segments = segmentize(path, features: features, duration: duration)
        let tempo = estimateTempo(signal, sampleRate: sampleRate)
        let chords = Arranger.uniqueOrdered(segments.map(\.chord))

        return SongAnalysis(key: key, tempo: tempo, segments: segments, chords: chords, duration: duration)
    }

    private static func loadMono(_ url: URL) throws -> ([Float], Double) {
        let file: AVAudioFile
        do {
            file = try AVAudioFile(forReading: url)
        } catch {
            throw AnalysisError.unreadable
        }
        let format = file.processingFormat
        let capacity = AVAudioFrameCount(file.length)
        guard capacity > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
            throw AnalysisError.unreadable
        }
        try file.read(into: buffer)
        guard let data = buffer.floatChannelData else { throw AnalysisError.unreadable }

        let channels = Int(format.channelCount)
        let count = Int(buffer.frameLength)
        var mono = [Float](repeating: 0, count: count)
        mono.withUnsafeMutableBufferPointer { output in
            for channel in 0..<channels {
                let input = data[channel]
                for index in 0..<count {
                    output[index] += input[index]
                }
            }
            if channels > 1 {
                let scale = 1 / Float(channels)
                for index in 0..<count {
                    output[index] *= scale
                }
            }
        }

        let factor = max(1, Int(format.sampleRate / 11025))
        guard factor > 1 else { return (mono, format.sampleRate) }
        let taps = 63
        guard count > taps * 2 else { throw AnalysisError.tooShort }
        let filter = lowpassFilter(taps: taps, cutoff: 0.45 / Double(factor))
        let reducedCount = (count - taps) / factor + 1
        var reduced = [Float](repeating: 0, count: reducedCount)
        mono.withUnsafeBufferPointer { input in
            filter.withUnsafeBufferPointer { coefficients in
                reduced.withUnsafeMutableBufferPointer { output in
                    vDSP_desamp(
                        input.baseAddress!,
                        vDSP_Stride(factor),
                        coefficients.baseAddress!,
                        output.baseAddress!,
                        vDSP_Length(reducedCount),
                        vDSP_Length(taps)
                    )
                }
            }
        }
        return (reduced, format.sampleRate / Double(factor))
    }

    private static func lowpassFilter(taps: Int, cutoff: Double) -> [Float] {
        let middle = Double(taps - 1) / 2
        let values = (0..<taps).map { index -> Double in
            let x = 2 * cutoff * (Double(index) - middle)
            let sinc = x == 0 ? 1 : sin(Double.pi * x) / (Double.pi * x)
            let phase = 2 * Double.pi * Double(index) / Double(taps - 1)
            let window = 0.42 - 0.5 * cos(phase) + 0.08 * cos(2 * phase)
            return 2 * cutoff * sinc * window
        }
        let sum = values.reduce(0, +)
        return values.map { Float($0 / sum) }
    }

    private static func extractFeatures(_ signal: [Float], sampleRate: Double) -> Features {
        let size = 8192
        let hop = 1024
        let analyzer = SpectrumAnalyzer(size: size)
        let binHz = sampleRate / Double(size)

        var spectra: [[Float]] = []
        var levels: [Float] = []
        var start = 0
        while start + size <= signal.count {
            spectra.append(analyzer.magnitudes(signal, from: start))
            var level: Float = 0
            signal.withUnsafeBufferPointer { pointer in
                vDSP_rmsqv(pointer.baseAddress! + start, 1, &level, vDSP_Length(size))
            }
            levels.append(level)
            start += hop
        }

        let tuning = estimateTuning(spectra, binHz: binHz)
        var treble: [[Float]] = []
        var bass: [[Float]] = []
        for magnitudes in spectra {
            var trebleFrame = [Float](repeating: 0, count: 12)
            var bassFrame = [Float](repeating: 0, count: 12)
            let top = magnitudes.max() ?? 0
            if top > 0 {
                for peak in findPeaks(magnitudes, lower: Int(50 / binHz), upper: Int(2000 / binHz), threshold: top * 0.02) {
                    let frequency = peak.bin * binHz
                    let midi = 69 + 12 * log2(frequency / 440) - tuning
                    let nearest = midi.rounded()
                    let deviation = abs(midi - nearest)
                    guard deviation <= 0.4 else { continue }
                    let shaping = cos(Double.pi * deviation)
                    let weight = Float(log1p(10 * Double(peak.magnitude / top)) * shaping * shaping)
                    let pitchClass = Notation.pitchClass(Int(nearest))
                    if frequency < 250 {
                        bassFrame[pitchClass] += weight
                    }
                    if frequency >= 100 {
                        trebleFrame[pitchClass] += weight
                    }
                }
            }
            treble.append(trebleFrame)
            bass.append(bassFrame)
        }

        treble = medianFilter(treble, radius: 3)
        bass = medianFilter(bass, radius: 3)

        var profile = [Float](repeating: 0, count: 12)
        for index in treble.indices {
            for pitch in 0..<12 {
                profile[pitch] += treble[index][pitch] + bass[index][pitch]
            }
        }

        return Features(
            treble: treble.map(unitLength),
            bass: bass.map(unitMaximum),
            levels: levels,
            profile: profile,
            hop: Double(hop) / sampleRate,
            offset: Double(size - hop) / 2 / sampleRate
        )
    }

    private static func findPeaks(_ magnitudes: [Float], lower: Int, upper: Int, threshold: Float) -> [Peak] {
        let first = max(2, lower)
        let last = min(magnitudes.count - 2, upper)
        guard last > first else { return [] }
        var peaks: [Peak] = []
        for bin in first..<last {
            let value = magnitudes[bin]
            guard value > threshold,
                  value > magnitudes[bin - 1],
                  value >= magnitudes[bin + 1],
                  value > magnitudes[bin - 2],
                  value >= magnitudes[bin + 2]
            else { continue }
            let left = log(Double(magnitudes[bin - 1]) + 1e-12)
            let center = log(Double(value) + 1e-12)
            let right = log(Double(magnitudes[bin + 1]) + 1e-12)
            let denominator = left - 2 * center + right
            let shift = abs(denominator) > 1e-12 ? 0.5 * (left - right) / denominator : 0
            peaks.append(Peak(bin: Double(bin) + max(-0.5, min(0.5, shift)), magnitude: value))
        }
        return peaks
    }

    private static func estimateTuning(_ spectra: [[Float]], binHz: Double) -> Double {
        var x = 0.0
        var y = 0.0
        for magnitudes in spectra {
            let top = magnitudes.max() ?? 0
            guard top > 0 else { continue }
            for peak in findPeaks(magnitudes, lower: Int(100 / binHz), upper: Int(2000 / binHz), threshold: top * 0.05) {
                let midi = 69 + 12 * log2(peak.bin * binHz / 440)
                let deviation = midi - midi.rounded()
                x += Double(peak.magnitude) * cos(2 * Double.pi * deviation)
                y += Double(peak.magnitude) * sin(2 * Double.pi * deviation)
            }
        }
        guard x != 0 || y != 0 else { return 0 }
        return atan2(y, x) / (2 * Double.pi)
    }

    private static func medianFilter(_ frames: [[Float]], radius: Int) -> [[Float]] {
        guard !frames.isEmpty else { return frames }
        var result = frames
        var window: [Float] = []
        for index in frames.indices {
            let lower = max(0, index - radius)
            let upper = min(frames.count - 1, index + radius)
            for pitch in 0..<12 {
                window.removeAll(keepingCapacity: true)
                for position in lower...upper {
                    window.append(frames[position][pitch])
                }
                window.sort()
                let count = window.count
                result[index][pitch] = count % 2 == 1 ? window[count / 2] : (window[count / 2 - 1] + window[count / 2]) / 2
            }
        }
        return result
    }

    private static func decode(_ features: Features, bonus: [Float]) -> [Int?] {
        let chordCount = candidates.count
        let stateCount = chordCount + 1
        let frameCount = features.treble.count
        guard frameCount > 0 else { return [] }
        let gate = (features.levels.max() ?? 0) * 0.05

        func emission(_ frame: Int) -> [Float] {
            var values = [Float](repeating: 0, count: stateCount)
            if features.levels[frame] < gate {
                values[chordCount] = 3
                return values
            }
            for state in 0..<chordCount {
                let similarity = dot(features.treble[frame], templates[state])
                let root = features.bass[frame][candidates[state].root]
                values[state] = 12 * (similarity + 0.3 * root) + bonus[state]
            }
            values[chordCount] = 12 * 0.55
            return values
        }

        var scores = emission(0)
        var pointers: [[Int]] = []
        for frame in 1..<frameCount {
            let values = emission(frame)
            var best = 0
            for state in 1..<stateCount where scores[state] > scores[best] {
                best = state
            }
            let change = scores[best] - 6
            var next = [Float](repeating: 0, count: stateCount)
            var back = [Int](repeating: 0, count: stateCount)
            for state in 0..<stateCount {
                if scores[state] >= change {
                    next[state] = scores[state] + values[state]
                    back[state] = state
                } else {
                    next[state] = change + values[state]
                    back[state] = best
                }
            }
            scores = next
            pointers.append(back)
        }

        var state = 0
        for candidate in 1..<stateCount where scores[candidate] > scores[state] {
            state = candidate
        }
        var path = [Int](repeating: 0, count: frameCount)
        path[frameCount - 1] = state
        for frame in stride(from: pointers.count - 1, through: 0, by: -1) {
            state = pointers[frame][state]
            path[frame] = state
        }

        var last = path.first { $0 < chordCount }
        return path.map { value -> Int? in
            if value < chordCount {
                last = value
            }
            return last
        }
    }

    private static func runs(_ path: [Int?], hop: Double) -> [Run] {
        var runs: [Run] = []
        for (index, value) in path.enumerated() {
            guard let value else { continue }
            if let lastRun = runs.last, lastRun.state == value {
                runs[runs.count - 1].end = index + 1
            } else {
                runs.append(Run(state: value, start: index, end: index + 1))
            }
        }
        var merged: [Run] = []
        for run in runs {
            let length = Double(run.end - run.start) * hop
            if length < 0.6, !merged.isEmpty {
                merged[merged.count - 1].end = run.end
                continue
            }
            if let lastRun = merged.last, lastRun.state == run.state {
                merged[merged.count - 1].end = run.end
                continue
            }
            merged.append(run)
        }
        return merged
    }

    private static func detectKey(_ features: Features, path: [Int?]) -> MusicalKey {
        var durations = [Double](repeating: 0, count: candidates.count)
        for value in path {
            if let value {
                durations[value] += 1
            }
        }
        let total = max(1, durations.reduce(0, +))
        let order = runs(path, hop: features.hop).map(\.state)
        let transitions = Array(zip(order, order.dropFirst()))

        func index(_ root: Int, minor: Bool) -> Int {
            Notation.pitchClass(root) * 2 + (minor ? 1 : 0)
        }

        var best = MusicalKey(tonic: 0, isMinor: false)
        var bestScore = -Double.infinity
        for tonic in 0..<12 {
            for isMinor in [false, true] {
                let key = MusicalKey(tonic: tonic, isMinor: isMinor)
                let diatonic = Set(key.diatonicChords)
                let tonicIndex = index(tonic, minor: isMinor)

                var fit = 0.0
                for (position, chord) in candidates.enumerated() where diatonic.contains(chord) {
                    fit += durations[position]
                }
                fit /= total

                let tonicShare = durations[tonicIndex] / total
                let profile = isMinor ? minorProfile : majorProfile
                let rotated = (0..<12).map { profile[Notation.pitchClass($0 - tonic)] }
                let fitToProfile = Double(correlation(features.profile, rotated))

                let sources: Set<Int>
                if isMinor {
                    sources = [index(tonic + 7, minor: false), index(tonic + 7, minor: true), index(tonic + 10, minor: false), index(tonic + 5, minor: true)]
                } else {
                    sources = [index(tonic + 7, minor: false), index(tonic + 5, minor: false)]
                }
                let resolutions = transitions.filter { $0.1 == tonicIndex && sources.contains($0.0) }.count
                let cadences = Double(resolutions) / Double(max(1, transitions.count))

                var edges = 0.0
                if order.first == tonicIndex {
                    edges += 0.15
                }
                if order.last == tonicIndex {
                    edges += 0.1
                }

                let score = fit + 0.5 * tonicShare + 0.3 * fitToProfile + 0.8 * cadences + edges
                if score > bestScore {
                    bestScore = score
                    best = key
                }
            }
        }
        return best
    }

    private static func segmentize(_ path: [Int?], features: Features, duration: Double) -> [ChordSegment] {
        let merged = runs(path, hop: features.hop)
        return merged.enumerated().map { position, run in
            let start = position == 0 ? 0 : Double(run.start) * features.hop + features.offset
            let end = position == merged.count - 1 ? duration : Double(run.end) * features.hop + features.offset
            return ChordSegment(chord: candidates[run.state], start: start, end: end)
        }
    }

    private static func estimateTempo(_ signal: [Float], sampleRate: Double) -> Double {
        let size = 1024
        let hop = 128
        let analyzer = SpectrumAnalyzer(size: size)
        var previous = [Float](repeating: 0, count: size / 2)
        var envelope: [Float] = []
        var start = 0
        while start + size <= signal.count {
            let magnitudes = analyzer.magnitudes(signal, from: start).map { log1p(10 * $0) }
            var flux: Float = 0
            for bin in 1..<magnitudes.count {
                let rise = magnitudes[bin] - previous[bin]
                if rise > 0 { flux += rise }
            }
            envelope.append(flux)
            previous = magnitudes
            start += hop
        }
        guard envelope.count > 256 else { return 0 }
        envelope[0] = 0

        let radius = 16
        var smoothed = [Float](repeating: 0, count: envelope.count)
        for index in 0..<envelope.count {
            let lower = max(0, index - radius)
            let upper = min(envelope.count - 1, index + radius)
            var sum: Float = 0
            for position in lower...upper {
                sum += envelope[position]
            }
            let mean = sum / Float(upper - lower + 1)
            smoothed[index] = max(0, envelope[index] - mean)
        }

        let frameRate = sampleRate / Double(hop)
        let minLag = max(1, Int(frameRate * 60 / 200))
        let maxLag = min(smoothed.count / 2, Int(frameRate * 60 / 60))
        guard maxLag > minLag + 2 else { return 0 }

        var scores = [Double](repeating: 0, count: maxLag + 2)
        smoothed.withUnsafeBufferPointer { pointer in
            for lag in minLag...(maxLag + 1) {
                var value: Float = 0
                vDSP_dotpr(pointer.baseAddress!, 1, pointer.baseAddress! + lag, 1, &value, vDSP_Length(smoothed.count - lag))
                let bpm = 60 * frameRate / Double(lag)
                let weight = exp(-0.5 * pow(log2(bpm / 115) / 0.85, 2))
                scores[lag] = Double(value) * weight
            }
        }

        var bestLag = minLag
        for lag in minLag...maxLag where scores[lag] > scores[bestLag] {
            bestLag = lag
        }
        var refined = Double(bestLag)
        if bestLag > minLag && bestLag < maxLag {
            let left = scores[bestLag - 1]
            let center = scores[bestLag]
            let right = scores[bestLag + 1]
            let denominator = left - 2 * center + right
            if abs(denominator) > 1e-12 {
                refined += max(-0.5, min(0.5, 0.5 * (left - right) / denominator))
            }
        }
        return (60 * frameRate / refined).rounded()
    }

    private static func unitLength(_ vector: [Float]) -> [Float] {
        let length = vector.reduce(0) { $0 + $1 * $1 }.squareRoot()
        guard length > 0 else { return vector }
        return vector.map { $0 / length }
    }

    private static func unitMaximum(_ vector: [Float]) -> [Float] {
        let top = vector.max() ?? 0
        guard top > 0 else { return vector }
        return vector.map { $0 / top }
    }

    private static func dot(_ lhs: [Float], _ rhs: [Float]) -> Float {
        var sum: Float = 0
        for index in 0..<min(lhs.count, rhs.count) {
            sum += lhs[index] * rhs[index]
        }
        return sum
    }

    private static func correlation(_ lhs: [Float], _ rhs: [Float]) -> Float {
        let meanLeft = lhs.reduce(0, +) / Float(lhs.count)
        let meanRight = rhs.reduce(0, +) / Float(rhs.count)
        var numerator: Float = 0
        var left: Float = 0
        var right: Float = 0
        for index in 0..<min(lhs.count, rhs.count) {
            let x = lhs[index] - meanLeft
            let y = rhs[index] - meanRight
            numerator += x * y
            left += x * x
            right += y * y
        }
        let denominator = (left * right).squareRoot()
        return denominator > 0 ? numerator / denominator : 0
    }
}
