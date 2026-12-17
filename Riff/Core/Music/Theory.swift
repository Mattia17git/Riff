import Foundation

struct Tuning: Identifiable, Hashable {
    let id: String
    let notes: [Int]

    var name: String { "tuning.\(id)".localized }

    var usesFlats: Bool {
        notes.contains { [1, 3, 6, 8, 10].contains(Notation.pitchClass($0)) } && id != "openD" && id != "openE"
    }

    func noteName(string: Int) -> String {
        Notation.name(notes[string], preferFlats: usesFlats)
    }

    var summary: String {
        notes.map { Notation.name($0, preferFlats: usesFlats) }.joined(separator: " ")
    }

    static let standard = Tuning(id: "standard", notes: [40, 45, 50, 55, 59, 64])
    static let halfStepDown = Tuning(id: "halfStepDown", notes: [39, 44, 49, 54, 58, 63])
    static let fullStepDown = Tuning(id: "fullStepDown", notes: [38, 43, 48, 53, 57, 62])
    static let dropD = Tuning(id: "dropD", notes: [38, 45, 50, 55, 59, 64])
    static let dropC = Tuning(id: "dropC", notes: [36, 43, 48, 53, 57, 62])
    static let openG = Tuning(id: "openG", notes: [38, 43, 50, 55, 59, 62])
    static let openD = Tuning(id: "openD", notes: [38, 45, 50, 54, 57, 62])
    static let openE = Tuning(id: "openE", notes: [40, 47, 52, 56, 59, 64])
    static let openC = Tuning(id: "openC", notes: [36, 43, 48, 55, 60, 64])
    static let dadgad = Tuning(id: "dadgad", notes: [38, 45, 50, 55, 57, 62])

    static let all: [Tuning] = [.standard, .halfStepDown, .fullStepDown, .dropD, .dropC, .openG, .openD, .openE, .openC, .dadgad]

    static func with(id: String) -> Tuning {
        all.first { $0.id == id } ?? .standard
    }
}

struct MusicalKey: Hashable {
    let tonic: Int
    let isMinor: Bool

    var prefersFlats: Bool {
        if isMinor {
            return [2, 7, 0, 5, 10, 3].contains(tonic)
        }
        return [5, 10, 3, 8, 1, 6].contains(tonic)
    }

    var name: String {
        Notation.name(tonic, preferFlats: prefersFlats) + " " + (isMinor ? "key.minor" : "key.major").localized
    }

    var shortName: String {
        Notation.name(tonic, preferFlats: prefersFlats) + (isMinor ? "m" : "")
    }

    var diatonicChords: [Chord] {
        let steps: [(Int, ChordQuality)]
        if isMinor {
            steps = [(0, .minor), (3, .major), (5, .minor), (7, .minor), (7, .major), (8, .major), (10, .major)]
        } else {
            steps = [(0, .major), (2, .minor), (4, .minor), (5, .major), (7, .major), (9, .minor)]
        }
        return steps.map { Chord(root: tonic + $0.0, quality: $0.1) }
    }

    func transposed(by semitones: Int) -> MusicalKey {
        MusicalKey(tonic: Notation.pitchClass(tonic + semitones), isMinor: isMinor)
    }
}

enum ScaleType: String, CaseIterable, Identifiable {
    case minorPentatonic
    case majorPentatonic
    case blues
    case major
    case naturalMinor

    var id: String { rawValue }

    var name: String { "scale.\(rawValue)".localized }

    var intervals: [Int] {
        switch self {
        case .minorPentatonic: return [0, 3, 5, 7, 10]
        case .majorPentatonic: return [0, 2, 4, 7, 9]
        case .blues: return [0, 3, 5, 6, 7, 10]
        case .major: return [0, 2, 4, 5, 7, 9, 11]
        case .naturalMinor: return [0, 2, 3, 5, 7, 8, 10]
        }
    }

    func pitchClasses(root: Int) -> Set<Int> {
        Set(intervals.map { Notation.pitchClass(root + $0) })
    }
}

struct StrumPattern: Identifiable, Hashable {
    enum Stroke: Hashable {
        case down
        case up
        case rest
    }

    let id: String
    let strokes: [Stroke]

    var name: String { "strum.\(id)".localized }

    static let folk = StrumPattern(id: "folk", strokes: [.down, .rest, .down, .up, .rest, .up, .down, .up])
    static let eighths = StrumPattern(id: "eighths", strokes: [.down, .up, .down, .up, .down, .up, .down, .up])
    static let ballad = StrumPattern(id: "ballad", strokes: [.down, .rest, .rest, .rest, .down, .rest, .down, .up])
    static let rock = StrumPattern(id: "rock", strokes: [.down, .down, .down, .down, .down, .down, .down, .down])
    static let quarters = StrumPattern(id: "quarters", strokes: [.down, .rest, .down, .rest, .down, .rest, .down, .rest])
    static let offbeat = StrumPattern(id: "offbeat", strokes: [.rest, .up, .rest, .up, .rest, .up, .rest, .up])

    static func recommended(tempo: Double, powerChords: Bool) -> [StrumPattern] {
        if powerChords {
            return [.rock, .eighths, .quarters]
        }
        if tempo > 0 && tempo < 85 {
            return [.ballad, .folk, .quarters]
        }
        if tempo >= 140 {
            return [.quarters, .rock, .offbeat]
        }
        return [.folk, .eighths, .offbeat]
    }
}

struct PlayingOption: Identifiable, Hashable {
    enum Kind: String {
        case recorded
        case easiest
        case original
        case downTuned
        case powerChords
    }

    let kind: Kind
    let tuning: Tuning
    let capo: Int
    let shapes: [Chord]
    let difficulty: Double

    var id: String { "\(kind.rawValue)-\(tuning.id)-\(capo)" }

    var title: String { "way.\(kind.rawValue)".localized }

    var level: String {
        if difficulty < 1.45 { return "level.beginner".localized }
        if difficulty < 2.4 { return "level.intermediate".localized }
        return "level.advanced".localized
    }

    var levelValue: Double {
        min(1, max(0.15, (difficulty - 0.8) / 2.6))
    }

    var shapeOffset: Int {
        kind == .downTuned ? 1 : -capo
    }

    func shape(for chord: Chord) -> Chord {
        if kind == .powerChords {
            return Chord(root: chord.root, quality: .power)
        }
        return chord.transposed(by: shapeOffset)
    }

    var setupSummary: String {
        let capoText = capo > 0 ? "song.capo.fret".localizedFormat(capo) : "song.capo.none".localized
        return "\(tuning.name) · \(capoText)"
    }
}

enum Arranger {
    static func options(for chords: [Chord], key: MusicalKey, preferredCapo: Int = 0) -> [PlayingOption] {
        guard !chords.isEmpty else { return [] }

        let originalScore = score(chords)
        var bestCapo = 0
        var bestScore = originalScore
        for capo in 1...7 {
            let candidate = score(chords.map { $0.transposed(by: -capo) }) + Double(capo) * 0.04
            if candidate < bestScore - 0.05 {
                bestScore = candidate
                bestCapo = capo
            }
        }

        var options: [PlayingOption] = []
        if preferredCapo > 0 {
            let recordedShapes = chords.map { $0.transposed(by: -preferredCapo) }
            options.append(PlayingOption(kind: .recorded, tuning: .standard, capo: preferredCapo, shapes: recordedShapes, difficulty: score(recordedShapes)))
        }
        options.append(PlayingOption(kind: .original, tuning: .standard, capo: 0, shapes: chords, difficulty: originalScore))
        if bestCapo != 0 && bestCapo != preferredCapo {
            let easiestShapes = chords.map { $0.transposed(by: -bestCapo) }
            options.append(PlayingOption(kind: .easiest, tuning: .standard, capo: bestCapo, shapes: easiestShapes, difficulty: score(easiestShapes)))
        }

        let downShapes = chords.map { $0.transposed(by: 1) }
        let downScore = score(downShapes)
        if downScore < originalScore - 0.3 || (key.prefersFlats && downScore <= originalScore) {
            options.append(PlayingOption(kind: .downTuned, tuning: .halfStepDown, capo: 0, shapes: downShapes, difficulty: downScore))
        }

        let power = uniqueOrdered(chords.map { Chord(root: $0.root, quality: .power) })
        let powerTuning: Tuning = (key.tonic == 2 && power.contains { $0.root == 2 }) ? .dropD : .standard
        options.append(PlayingOption(kind: .powerChords, tuning: powerTuning, capo: 0, shapes: power, difficulty: score(power)))

        return options
    }

    static func score(_ shapes: [Chord]) -> Double {
        guard !shapes.isEmpty else { return 0 }
        let values = shapes.map { ChordLibrary.difficulty(for: $0) }
        let average = values.reduce(0, +) / Double(values.count)
        let hard = Double(values.filter { $0 >= 3 }.count)
        return average + hard * 0.35
    }

    static func uniqueOrdered(_ chords: [Chord]) -> [Chord] {
        var seen = Set<Chord>()
        return chords.filter { seen.insert($0).inserted }
    }
}
