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
}

enum AnalysisError: Error {
    case unreadable
    case tooShort
    case silent
}

enum SongAnalyzer {
    private struct Chromagram {
        let frames: [[Float]]
        let levels: [Float]
        let hop: Double
        let offset: Double
    }

    private struct Run {
        var chord: Chord
        var start: Int
        var end: Int
    }

    private static let majorProfile: [Float] = [6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88]
    private static let minorProfile: [Float] = [6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17]

    static func analyze(fileURL: URL) throws -> SongAnalysis {
        let (signal, sampleRate) = try loadMono(fileURL)
        guard signal.count > Int(sampleRate * 4) else { throw AnalysisError.tooShort }

        let chroma = chromagram(signal, sampleRate: sampleRate)
        guard !chroma.frames.isEmpty else { throw AnalysisError.tooShort }
        let loudest = chroma.levels.max() ?? 0
        guard loudest > 0.001 else { throw AnalysisError.silent }
        let gate = loudest * 0.08

        let key = detectKey(chroma, gate: gate)
        let path = decode(chroma, gate: gate, key: key)
        let duration = Double(signal.count) / sampleRate
        let segments = segmentize(path, hop: chroma.hop, offset: chroma.offset, duration: duration)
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
        let reducedCount = count / factor
        var reduced = [Float](repeating: 0, count: reducedCount)
        mono.withUnsafeBufferPointer { input in
            reduced.withUnsafeMutableBufferPointer { output in
                for index in 0..<reducedCount {
                    var sum: Float = 0
                    let base = index * factor
                    for step in 0..<factor {
                        sum += input[base + step]
                    }
                    output[index] = sum / Float(factor)
                }
            }
        }
        return (reduced, format.sampleRate / Double(factor))
    }

    private static func chromagram(_ signal: [Float], sampleRate: Double) -> Chromagram {
        let size = 4096
        let hop = 2048
        let half = size / 2
        let analyzer = SpectrumAnalyzer(size: size)

        var binClass = [Int](repeating: -1, count: half)
        var binWeight = [Float](repeating: 0, count: half)
        for bin in 1..<half {
            let frequency = Double(bin) * sampleRate / Double(size)
            guard frequency >= 65, frequency <= 2100 else { continue }
            let midi = 69 + 12 * log2(frequency / 440)
            let nearest = midi.rounded()
            binClass[bin] = Notation.pitchClass(Int(nearest))
            binWeight[bin] = Float(max(0, 1 - 1.6 * abs(midi - nearest)))
        }

        var frames: [[Float]] = []
        var levels: [Float] = []
        var start = 0
        while start + size <= signal.count {
            let magnitudes = analyzer.magnitudes(signal, from: start)
            let peak = magnitudes.max() ?? 0
            var chroma = [Float](repeating: 0, count: 12)
            if peak > 0 {
                for bin in 1..<half where binClass[bin] >= 0 {
                    chroma[binClass[bin]] += log1p(100 * magnitudes[bin] / peak) * binWeight[bin]
                }
            }
            let floor = chroma.min() ?? 0
            chroma = chroma.map { $0 - floor }
            let top = chroma.max() ?? 0
            if top > 0 {
                chroma = chroma.map { $0 / top }
            }
            var level: Float = 0
            signal.withUnsafeBufferPointer { pointer in
                vDSP_rmsqv(pointer.baseAddress! + start, 1, &level, vDSP_Length(size))
            }
            frames.append(chroma)
            levels.append(level)
            start += hop
        }
        let hopSeconds = Double(hop) / sampleRate
        return Chromagram(frames: frames, levels: levels, hop: hopSeconds, offset: Double(size - hop) / 2 / sampleRate)
    }

    private static func detectKey(_ chroma: Chromagram, gate: Float) -> MusicalKey {
        var total = [Float](repeating: 0, count: 12)
        for (index, frame) in chroma.frames.enumerated() where chroma.levels[index] > gate {
            for pitch in 0..<12 {
                total[pitch] += frame[pitch]
            }
        }
        var best = MusicalKey(tonic: 0, isMinor: false)
        var bestScore = -Float.infinity
        for tonic in 0..<12 {
            for isMinor in [false, true] {
                let profile = isMinor ? minorProfile : majorProfile
                let rotated = (0..<12).map { profile[Notation.pitchClass($0 - tonic)] }
                let score = correlation(total, rotated)
                if score > bestScore {
                    bestScore = score
                    best = MusicalKey(tonic: tonic, isMinor: isMinor)
                }
            }
        }
        return best
    }

    private static func decode(_ chroma: Chromagram, gate: Float, key: MusicalKey) -> [Chord] {
        let candidates: [Chord] = (0..<12).flatMap { root in
            [Chord(root: root, quality: .major), Chord(root: root, quality: .minor)]
        }
        let templates: [[Float]] = candidates.map { chord in
            var template = [Float](repeating: 0, count: 12)
            for (position, interval) in chord.quality.intervals.enumerated() {
                template[Notation.pitchClass(chord.root + interval)] = position == 0 ? 1 : 0.85
            }
            return normalized(template)
        }
        let diatonic = Set(key.diatonicChords)
        let bonus: [Float] = candidates.map { diatonic.contains($0) ? 0.9 : 0 }
        let count = candidates.count
        let stay = Float(log(0.9))
        let move = Float(log(0.1 / Double(count - 1)))

        var scores = [Float](repeating: 0, count: count)
        var pointers: [[Int]] = []
        for (time, frame) in chroma.frames.enumerated() {
            let vector = normalized(frame)
            let audible = chroma.levels[time] > gate
            var emission = [Float](repeating: 0, count: count)
            for state in 0..<count {
                let similarity = audible ? dot(vector, templates[state]) : 0
                emission[state] = 10 * similarity + bonus[state]
            }
            if time == 0 {
                scores = emission
                pointers.append(Array(0..<count))
                continue
            }
            var bestPrevious = 0
            for state in 1..<count where scores[state] > scores[bestPrevious] {
                bestPrevious = state
            }
            var next = [Float](repeating: 0, count: count)
            var back = [Int](repeating: 0, count: count)
            for state in 0..<count {
                let keep = scores[state] + stay
                let change = scores[bestPrevious] + move
                if keep >= change {
                    next[state] = keep + emission[state]
                    back[state] = state
                } else {
                    next[state] = change + emission[state]
                    back[state] = bestPrevious
                }
            }
            scores = next
            pointers.append(back)
        }

        guard !pointers.isEmpty else { return [] }
        var state = 0
        for index in 1..<count where scores[index] > scores[state] {
            state = index
        }
        var path = [Int](repeating: 0, count: pointers.count)
        for time in stride(from: pointers.count - 1, through: 0, by: -1) {
            path[time] = state
            state = pointers[time][state]
        }
        return path.map { candidates[$0] }
    }

    private static func segmentize(_ path: [Chord], hop: Double, offset: Double, duration: Double) -> [ChordSegment] {
        var runs: [Run] = []
        for (index, chord) in path.enumerated() {
            if let last = runs.last, last.chord == chord {
                runs[runs.count - 1].end = index + 1
            } else {
                runs.append(Run(chord: chord, start: index, end: index + 1))
            }
        }
        var merged: [Run] = []
        for run in runs {
            let length = Double(run.end - run.start) * hop
            if length < 0.6, !merged.isEmpty {
                merged[merged.count - 1].end = run.end
                continue
            }
            if let last = merged.last, last.chord == run.chord {
                merged[merged.count - 1].end = run.end
                continue
            }
            merged.append(run)
        }
        return merged.enumerated().map { position, run in
            let start = position == 0 ? 0 : Double(run.start) * hop + offset
            let end = position == merged.count - 1 ? duration : Double(run.end) * hop + offset
            return ChordSegment(chord: run.chord, start: start, end: end)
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

    private static func normalized(_ vector: [Float]) -> [Float] {
        let length = vector.reduce(0) { $0 + $1 * $1 }.squareRoot()
        guard length > 0 else { return vector }
        return vector.map { $0 / length }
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
