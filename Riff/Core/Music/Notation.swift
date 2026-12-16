import Foundation

enum NoteNaming: String, CaseIterable, Identifiable {
    case english
    case solfege

    var id: String { rawValue }

    var sample: String {
        switch self {
        case .english: return "C D E"
        case .solfege: return "Do Re Mi"
        }
    }
}

enum AccidentalPreference: String, CaseIterable, Identifiable {
    case auto
    case sharps
    case flats

    var id: String { rawValue }

    var title: String { "accidentals.\(rawValue)".localized }
}

enum Notation {
    static var naming: NoteNaming = .english
    static var accidentals: AccidentalPreference = .auto

    private static let englishSharps = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
    private static let englishFlats = ["C", "D♭", "D", "E♭", "E", "F", "G♭", "G", "A♭", "A", "B♭", "B"]
    private static let englishCommon = ["C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B"]
    private static let solfegeSharps = ["Do", "Do♯", "Re", "Re♯", "Mi", "Fa", "Fa♯", "Sol", "Sol♯", "La", "La♯", "Si"]
    private static let solfegeFlats = ["Do", "Re♭", "Re", "Mi♭", "Mi", "Fa", "Sol♭", "Sol", "La♭", "La", "Si♭", "Si"]
    private static let solfegeCommon = ["Do", "Do♯", "Re", "Mi♭", "Mi", "Fa", "Fa♯", "Sol", "La♭", "La", "Si♭", "Si"]

    static func pitchClass(_ value: Int) -> Int {
        ((value % 12) + 12) % 12
    }

    static func name(_ pitchClass: Int, preferFlats: Bool? = nil) -> String {
        let index = Notation.pitchClass(pitchClass)
        let flats: Bool?
        switch accidentals {
        case .sharps: flats = false
        case .flats: flats = true
        case .auto: flats = preferFlats
        }
        switch naming {
        case .english:
            if let flats {
                return flats ? englishFlats[index] : englishSharps[index]
            }
            return englishCommon[index]
        case .solfege:
            if let flats {
                return flats ? solfegeFlats[index] : solfegeSharps[index]
            }
            return solfegeCommon[index]
        }
    }

    static func name(midi: Int, preferFlats: Bool? = nil) -> String {
        name(midi, preferFlats: preferFlats) + "\(midi / 12 - 1)"
    }

    static func intervalName(_ semitones: Int) -> String {
        let names = ["R", "♭2", "2", "♭3", "3", "4", "♭5", "5", "♯5", "6", "♭7", "7"]
        return names[pitchClass(semitones)]
    }
}

enum Pitch {
    static func frequency(midi: Double, reference: Double) -> Double {
        reference * pow(2, (midi - 69) / 12)
    }

    static func midi(frequency: Double, reference: Double) -> Double {
        69 + 12 * log2(frequency / reference)
    }

    static func cents(from frequency: Double, to target: Double) -> Double {
        1200 * log2(frequency / target)
    }
}
