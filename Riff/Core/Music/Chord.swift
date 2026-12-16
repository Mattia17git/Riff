import Foundation

enum ChordQuality: String, CaseIterable, Identifiable, Codable {
    case major
    case minor
    case dominant7
    case major7
    case minor7
    case sus2
    case sus4
    case diminished
    case augmented
    case power

    var id: String { rawValue }

    var suffix: String {
        switch self {
        case .major: return ""
        case .minor: return "m"
        case .dominant7: return "7"
        case .major7: return "maj7"
        case .minor7: return "m7"
        case .sus2: return "sus2"
        case .sus4: return "sus4"
        case .diminished: return "dim"
        case .augmented: return "aug"
        case .power: return "5"
        }
    }

    var label: String {
        switch self {
        case .major: return "quality.major".localized
        case .minor: return "quality.minor".localized
        default: return suffix
        }
    }

    var intervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .dominant7: return [0, 4, 7, 10]
        case .major7: return [0, 4, 7, 11]
        case .minor7: return [0, 3, 7, 10]
        case .sus2: return [0, 2, 7]
        case .sus4: return [0, 5, 7]
        case .diminished: return [0, 3, 6]
        case .augmented: return [0, 4, 8]
        case .power: return [0, 7]
        }
    }
}

struct Chord: Hashable, Codable, Identifiable {
    var root: Int
    var quality: ChordQuality

    var id: String { "\(root)-\(quality.rawValue)" }

    init(root: Int, quality: ChordQuality) {
        self.root = Notation.pitchClass(root)
        self.quality = quality
    }

    func transposed(by semitones: Int) -> Chord {
        Chord(root: root + semitones, quality: quality)
    }

    func name(preferFlats: Bool? = nil) -> String {
        Notation.name(root, preferFlats: preferFlats) + quality.suffix
    }

    var pitchClasses: [Int] {
        quality.intervals.map { Notation.pitchClass(root + $0) }
    }
}

struct ChordVoicing: Hashable, Identifiable {
    struct Barre: Hashable {
        let fret: Int
        let fromString: Int
        let toString: Int
    }

    let frets: [Int]
    let fingers: [Int]
    let barre: Barre?
    let difficulty: Double

    var id: String { frets.map(String.init).joined(separator: ",") }

    var baseFret: Int {
        let pressed = frets.filter { $0 > 0 }
        guard let highest = pressed.max(), let lowest = pressed.min() else { return 1 }
        return highest <= 4 ? 1 : lowest
    }

    func midiNotes(tuning: [Int]) -> [Int] {
        zip(frets, tuning).compactMap { fret, open in fret < 0 ? nil : open + fret }
    }
}

enum ChordLibrary {
    private struct OpenShape {
        let root: Int
        let quality: ChordQuality
        let frets: [Int]
        let fingers: [Int]
        let difficulty: Double
    }

    private struct MovableShape {
        let quality: ChordQuality
        let stringRoot: Int
        let offsets: [Int?]
        let fingers: [Int]
        let barreFrom: Int?
    }

    private static let openShapes: [OpenShape] = [
        OpenShape(root: 0, quality: .major, frets: [-1, 3, 2, 0, 1, 0], fingers: [0, 3, 2, 0, 1, 0], difficulty: 1),
        OpenShape(root: 2, quality: .major, frets: [-1, -1, 0, 2, 3, 2], fingers: [0, 0, 0, 1, 3, 2], difficulty: 1),
        OpenShape(root: 7, quality: .major, frets: [3, 2, 0, 0, 0, 3], fingers: [2, 1, 0, 0, 0, 3], difficulty: 1),
        OpenShape(root: 5, quality: .major, frets: [-1, -1, 3, 2, 1, 1], fingers: [0, 0, 3, 2, 1, 1], difficulty: 2),
        OpenShape(root: 2, quality: .minor, frets: [-1, -1, 0, 2, 3, 1], fingers: [0, 0, 0, 2, 3, 1], difficulty: 1),
        OpenShape(root: 0, quality: .dominant7, frets: [-1, 3, 2, 3, 1, 0], fingers: [0, 3, 2, 4, 1, 0], difficulty: 1.5),
        OpenShape(root: 2, quality: .dominant7, frets: [-1, -1, 0, 2, 1, 2], fingers: [0, 0, 0, 2, 1, 3], difficulty: 1),
        OpenShape(root: 7, quality: .dominant7, frets: [3, 2, 0, 0, 0, 1], fingers: [3, 2, 0, 0, 0, 1], difficulty: 1),
        OpenShape(root: 11, quality: .dominant7, frets: [-1, 2, 1, 2, 0, 2], fingers: [0, 2, 1, 3, 0, 4], difficulty: 1.5),
        OpenShape(root: 0, quality: .major7, frets: [-1, 3, 2, 0, 0, 0], fingers: [0, 3, 2, 0, 0, 0], difficulty: 1),
        OpenShape(root: 2, quality: .major7, frets: [-1, -1, 0, 2, 2, 2], fingers: [0, 0, 0, 1, 1, 1], difficulty: 1),
        OpenShape(root: 5, quality: .major7, frets: [-1, -1, 3, 2, 1, 0], fingers: [0, 0, 3, 2, 1, 0], difficulty: 1),
        OpenShape(root: 7, quality: .major7, frets: [3, 2, 0, 0, 0, 2], fingers: [3, 2, 0, 0, 0, 1], difficulty: 1),
        OpenShape(root: 2, quality: .minor7, frets: [-1, -1, 0, 2, 1, 1], fingers: [0, 0, 0, 2, 1, 1], difficulty: 1),
        OpenShape(root: 11, quality: .minor7, frets: [-1, 2, 0, 2, 0, 2], fingers: [0, 1, 0, 2, 0, 3], difficulty: 1.5),
        OpenShape(root: 2, quality: .sus2, frets: [-1, -1, 0, 2, 3, 0], fingers: [0, 0, 0, 1, 3, 0], difficulty: 1),
        OpenShape(root: 0, quality: .sus2, frets: [-1, 3, 0, 0, 3, 3], fingers: [0, 1, 0, 0, 3, 4], difficulty: 1.5),
        OpenShape(root: 2, quality: .sus4, frets: [-1, -1, 0, 2, 3, 3], fingers: [0, 0, 0, 1, 2, 3], difficulty: 1),
        OpenShape(root: 7, quality: .sus4, frets: [3, 3, 0, 0, 1, 3], fingers: [2, 3, 0, 0, 1, 4], difficulty: 1.5)
    ]

    private static let movableShapes: [MovableShape] = [
        MovableShape(quality: .major, stringRoot: 4, offsets: [0, 2, 2, 1, 0, 0], fingers: [1, 3, 4, 2, 1, 1], barreFrom: 0),
        MovableShape(quality: .minor, stringRoot: 4, offsets: [0, 2, 2, 0, 0, 0], fingers: [1, 3, 4, 1, 1, 1], barreFrom: 0),
        MovableShape(quality: .dominant7, stringRoot: 4, offsets: [0, 2, 0, 1, 0, 0], fingers: [1, 3, 1, 2, 1, 1], barreFrom: 0),
        MovableShape(quality: .major7, stringRoot: 4, offsets: [0, 2, 1, 1, 0, 0], fingers: [1, 4, 2, 3, 1, 1], barreFrom: 0),
        MovableShape(quality: .minor7, stringRoot: 4, offsets: [0, 2, 0, 0, 0, 0], fingers: [1, 3, 1, 1, 1, 1], barreFrom: 0),
        MovableShape(quality: .sus4, stringRoot: 4, offsets: [0, 2, 2, 2, 0, 0], fingers: [1, 2, 3, 4, 1, 1], barreFrom: 0),
        MovableShape(quality: .diminished, stringRoot: 4, offsets: [0, 1, 2, 0, nil, nil], fingers: [1, 2, 3, 1, 0, 0], barreFrom: nil),
        MovableShape(quality: .augmented, stringRoot: 4, offsets: [0, nil, 2, 1, 1, nil], fingers: [1, 0, 4, 2, 3, 0], barreFrom: nil),
        MovableShape(quality: .power, stringRoot: 4, offsets: [0, 2, 2, nil, nil, nil], fingers: [1, 3, 4, 0, 0, 0], barreFrom: nil),
        MovableShape(quality: .major, stringRoot: 9, offsets: [nil, 0, 2, 2, 2, 0], fingers: [0, 1, 2, 3, 4, 1], barreFrom: 1),
        MovableShape(quality: .minor, stringRoot: 9, offsets: [nil, 0, 2, 2, 1, 0], fingers: [0, 1, 3, 4, 2, 1], barreFrom: 1),
        MovableShape(quality: .dominant7, stringRoot: 9, offsets: [nil, 0, 2, 0, 2, 0], fingers: [0, 1, 3, 1, 4, 1], barreFrom: 1),
        MovableShape(quality: .major7, stringRoot: 9, offsets: [nil, 0, 2, 1, 2, 0], fingers: [0, 1, 3, 2, 4, 1], barreFrom: 1),
        MovableShape(quality: .minor7, stringRoot: 9, offsets: [nil, 0, 2, 0, 1, 0], fingers: [0, 1, 3, 1, 2, 1], barreFrom: 1),
        MovableShape(quality: .sus2, stringRoot: 9, offsets: [nil, 0, 2, 2, 0, 0], fingers: [0, 1, 3, 4, 1, 1], barreFrom: 1),
        MovableShape(quality: .sus4, stringRoot: 9, offsets: [nil, 0, 2, 2, 3, 0], fingers: [0, 1, 2, 3, 4, 1], barreFrom: 1),
        MovableShape(quality: .diminished, stringRoot: 9, offsets: [nil, 0, 1, 2, 1, nil], fingers: [0, 1, 2, 4, 3, 0], barreFrom: nil),
        MovableShape(quality: .augmented, stringRoot: 9, offsets: [nil, 0, 3, 2, 2, nil], fingers: [0, 1, 4, 2, 3, 0], barreFrom: nil),
        MovableShape(quality: .power, stringRoot: 9, offsets: [nil, 0, 2, 2, nil, nil], fingers: [0, 1, 3, 4, 0, 0], barreFrom: nil)
    ]

    static func voicings(for chord: Chord) -> [ChordVoicing] {
        var result: [ChordVoicing] = []
        for shape in openShapes where shape.root == chord.root && shape.quality == chord.quality {
            result.append(ChordVoicing(frets: shape.frets, fingers: shape.fingers, barre: nil, difficulty: shape.difficulty))
        }
        for shape in movableShapes where shape.quality == chord.quality {
            let fret = Notation.pitchClass(chord.root - shape.stringRoot)
            result.append(voicing(from: shape, at: fret))
        }
        var seen = Set<[Int]>()
        let unique = result.filter { seen.insert($0.frets).inserted }
        return unique.sorted { lhs, rhs in
            if lhs.difficulty != rhs.difficulty { return lhs.difficulty < rhs.difficulty }
            return lhs.baseFret < rhs.baseFret
        }
    }

    static func difficulty(for chord: Chord) -> Double {
        voicings(for: chord).first?.difficulty ?? 3
    }

    private static func voicing(from shape: MovableShape, at fret: Int) -> ChordVoicing {
        let frets = shape.offsets.map { offset -> Int in
            guard let offset else { return -1 }
            return offset + fret
        }
        var fingers = zip(frets, shape.fingers).map { pair -> Int in
            pair.0 <= 0 ? 0 : pair.1
        }
        if fret == 0 {
            fingers = fingers.map { max(0, $0 - 1) }
        }
        var barre: ChordVoicing.Barre?
        if fret > 0, let from = shape.barreFrom {
            barre = ChordVoicing.Barre(fret: fret, fromString: from, toString: 5)
        }
        let difficulty: Double
        if fret == 0 {
            difficulty = (shape.quality == .diminished || shape.quality == .augmented) ? 1.5 : 1
        } else if barre != nil {
            difficulty = fret >= 7 ? 3.3 : 3
        } else if shape.quality == .power {
            difficulty = 1.5
        } else {
            difficulty = 2.5
        }
        return ChordVoicing(frets: frets, fingers: fingers, barre: barre, difficulty: difficulty)
    }
}
