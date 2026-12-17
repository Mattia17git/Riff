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
    private struct Entry {
        let title: String
        let artist: String
        let capo: Int
        let tempo: Double
        let key: String
        let sections: [(String, String)]
    }

    private static let entries: [Entry] = [
        Entry(title: "Wonderwall", artist: "Oasis", capo: 2, tempo: 87, key: "F#m", sections: [
            ("verse", "Em7 G Dsus4 Asus4"),
            ("prechorus", "C D Em C D G"),
            ("chorus", "C Em G Em")
        ]),
        Entry(title: "Let It Be", artist: "The Beatles", capo: 0, tempo: 72, key: "C", sections: [
            ("verse", "C G Am F C G F C"),
            ("chorus", "Am G F C C G F C")
        ]),
        Entry(title: "Knockin' on Heaven's Door", artist: "Bob Dylan", capo: 0, tempo: 69, key: "G", sections: [
            ("verse", "G D Am G D C"),
            ("chorus", "G D Am G D C")
        ]),
        Entry(title: "Hotel California", artist: "Eagles", capo: 7, tempo: 74, key: "Bm", sections: [
            ("verse", "Am E G D F C Dm E"),
            ("chorus", "F C E Am F C Dm E")
        ]),
        Entry(title: "Wish You Were Here", artist: "Pink Floyd", capo: 0, tempo: 60, key: "G", sections: [
            ("intro", "Em G Em G Em A Em A G"),
            ("verse", "C D Am G D C Am G")
        ]),
        Entry(title: "Perfect", artist: "Ed Sheeran", capo: 1, tempo: 63, key: "G#", sections: [
            ("verse", "G Em C D"),
            ("chorus", "Em C G D")
        ]),
        Entry(title: "Zombie", artist: "The Cranberries", capo: 0, tempo: 84, key: "Em", sections: [
            ("verse", "Em C G D"),
            ("chorus", "Em C G D")
        ]),
        Entry(title: "Stand by Me", artist: "Ben E. King", capo: 0, tempo: 118, key: "A", sections: [
            ("verse", "A F#m D E A"),
            ("chorus", "A F#m D E A")
        ]),
        Entry(title: "Sweet Home Alabama", artist: "Lynyrd Skynyrd", capo: 0, tempo: 98, key: "D", sections: [
            ("verse", "D C G"),
            ("chorus", "D C G")
        ]),
        Entry(title: "Good Riddance (Time of Your Life)", artist: "Green Day", capo: 0, tempo: 95, key: "G", sections: [
            ("verse", "G C D"),
            ("chorus", "Em D C G")
        ]),
        Entry(title: "Brown Eyed Girl", artist: "Van Morrison", capo: 0, tempo: 150, key: "G", sections: [
            ("verse", "G C G D"),
            ("chorus", "C D G Em C D G D")
        ]),
        Entry(title: "Hallelujah", artist: "Leonard Cohen", capo: 0, tempo: 56, key: "C", sections: [
            ("verse", "C Am C Am F G C G C F G Am F G E Am"),
            ("chorus", "F Am F C G C")
        ]),
        Entry(title: "Someone Like You", artist: "Adele", capo: 2, tempo: 67, key: "A", sections: [
            ("verse", "G Bm Em C"),
            ("chorus", "G D Em C")
        ]),
        Entry(title: "Viva la Vida", artist: "Coldplay", capo: 1, tempo: 138, key: "G#", sections: [
            ("verse", "C D G Em"),
            ("chorus", "C D G Em")
        ]),
        Entry(title: "Creep", artist: "Radiohead", capo: 0, tempo: 92, key: "G", sections: [
            ("verse", "G B C Cm"),
            ("chorus", "G B C Cm")
        ]),
        Entry(title: "Smells Like Teen Spirit", artist: "Nirvana", capo: 0, tempo: 117, key: "Fm", sections: [
            ("verse", "F5 A#5 G#5 C#5"),
            ("chorus", "F5 A#5 G#5 C#5")
        ]),
        Entry(title: "Wake Me Up", artist: "Avicii", capo: 0, tempo: 124, key: "Bm", sections: [
            ("verse", "Bm G D A"),
            ("chorus", "Bm G D A")
        ]),
        Entry(title: "Counting Stars", artist: "OneRepublic", capo: 4, tempo: 122, key: "C#m", sections: [
            ("verse", "Am C G F"),
            ("chorus", "Am C G F")
        ]),
        Entry(title: "Hey There Delilah", artist: "Plain White T's", capo: 0, tempo: 104, key: "D", sections: [
            ("verse", "D F#m D F#m G A Bm A"),
            ("chorus", "D Bm D Bm D")
        ]),
        Entry(title: "I'm Yours", artist: "Jason Mraz", capo: 4, tempo: 151, key: "B", sections: [
            ("verse", "G D Em C"),
            ("chorus", "G D Em C")
        ]),
        Entry(title: "Shape of You", artist: "Ed Sheeran", capo: 4, tempo: 96, key: "C#m", sections: [
            ("verse", "Am Dm F G"),
            ("chorus", "Am Dm F G")
        ]),
        Entry(title: "Someone You Loved", artist: "Lewis Capaldi", capo: 1, tempo: 110, key: "C#", sections: [
            ("verse", "C E Am G F"),
            ("chorus", "C E Am G F")
        ]),
        Entry(title: "Blinding Lights", artist: "The Weeknd", capo: 1, tempo: 171, key: "Fm", sections: [
            ("verse", "Em Bm D A"),
            ("chorus", "Em Bm D A")
        ]),
        Entry(title: "Wonderful Tonight", artist: "Eric Clapton", capo: 0, tempo: 96, key: "G", sections: [
            ("verse", "G D C D"),
            ("bridge", "C D G Em C D G")
        ])
    ]

    static let sheets: [SongSheet] = entries.compactMap { entry in
        guard let key = parseKey(entry.key) else { return nil }
        let sections = entry.sections.map { name, chords in
            ChordSection(name: name, chords: chords.split(separator: " ").compactMap { parse(String($0)) })
        }
        return SongSheet(title: entry.title, artist: entry.artist, capo: entry.capo, tempo: entry.tempo, key: key, sections: sections)
    }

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
