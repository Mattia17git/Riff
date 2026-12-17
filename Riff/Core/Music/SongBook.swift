import Foundation

struct ChordSection: Hashable {
    let name: String
    let chords: [Chord]
}

struct SongSheet: Identifiable {
    let title: String
    let artist: String
    let capo: Int
    let tempo: Double
    let key: MusicalKey
    let sections: [ChordSection]

    var id: String { "\(title)-\(artist)" }

    var searchQuery: String { "\(title) \(artist)" }

    var analysis: SongAnalysis {
        let sounding = sections.map { section in
            ChordSection(name: section.name, chords: section.chords.map { $0.transposed(by: capo) })
        }
        let chords = Arranger.uniqueOrdered(sounding.flatMap(\.chords))
        return SongAnalysis(key: key, tempo: tempo, segments: [], chords: chords, duration: 0, sections: sounding, isVerified: true, capo: capo)
    }
}

enum SongBook {
    private struct Entry: Decodable {
        struct Section: Decodable {
            let name: String
            let chords: String
        }

        let title: String
        let artist: String
        let capo: Int
        let tempo: Double
        let key: String
        let sections: [Section]
    }

    static let sheets: [SongSheet] = {
        guard let url = Bundle.main.url(forResource: "songbook", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([Entry].self, from: data)
        else { return [] }
        return entries.compactMap { entry in
            guard let key = parseKey(entry.key) else { return nil }
            let sections = entry.sections.map { section in
                ChordSection(name: section.name, chords: section.chords.split(separator: " ").compactMap { parse(String($0)) })
            }
            return SongSheet(title: entry.title, artist: entry.artist, capo: entry.capo, tempo: entry.tempo, key: key, sections: sections)
        }
    }()

    static func match(_ track: Track) -> SongSheet? {
        let title = TextMatching.normalize(track.title)
        let artist = TextMatching.normalize(track.artist)
        return sheets.first { sheet in
            TextMatching.normalize(sheet.title) == title && artist.contains(TextMatching.normalize(sheet.artist))
        }
    }

    static func parse(_ symbol: String) -> Chord? {
        let names: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
        guard let first = symbol.first, let base = names[first] else { return nil }
        var rest = symbol.dropFirst()
        var root = base
        if rest.first == "#" {
            root += 1
            rest = rest.dropFirst()
        } else if rest.first == "b" {
            root -= 1
            rest = rest.dropFirst()
        }
        let qualities: [String: ChordQuality] = [
            "": .major, "m": .minor, "7": .dominant7, "maj7": .major7, "m7": .minor7,
            "sus2": .sus2, "sus4": .sus4, "dim": .diminished, "aug": .augmented, "5": .power
        ]
        guard let quality = qualities[String(rest)] else { return nil }
        return Chord(root: root, quality: quality)
    }

    private static func parseKey(_ text: String) -> MusicalKey? {
        let isMinor = text.hasSuffix("m")
        guard let chord = parse(isMinor ? String(text.dropLast()) : text) else { return nil }
        return MusicalKey(tonic: chord.root, isMinor: isMinor)
    }
}
