import Foundation

struct Track: Identifiable, Hashable, Codable {
    enum Source: String, Codable {
        case spotify
        case catalog
    }

    let id: String
    let title: String
    let artist: String
    let album: String
    let artworkURL: URL?
    let durationMs: Int
    let spotifyURI: String?
    let spotifyURL: URL?
    let previewURL: URL?
    let source: Source

    var primaryArtist: String {
        artist.components(separatedBy: ", ").first ?? artist
    }

    var durationText: String {
        let seconds = durationMs / 1000
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    var spotifyID: String? {
        guard let spotifyURI, spotifyURI.hasPrefix("spotify:track:") else { return nil }
        return String(spotifyURI.dropFirst("spotify:track:".count))
    }

    var spotifySearchURL: URL? {
        let query = "\(primaryArtist) \(TextMatching.cleanTitle(title))"
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return URL(string: "https://open.spotify.com/search/\(encoded)")
    }
}

enum TextMatching {
    static func cleanTitle(_ title: String) -> String {
        var value = title.replacingOccurrences(of: "\\s*[\\(\\[].*?[\\)\\]]", with: "", options: .regularExpression)
        if let dash = value.range(of: " - ") {
            value = String(value[..<dash.lowerBound])
        }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func words(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en"))
        let mapped = folded.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? Character($0) : " " }
        return " " + String(mapped).split(separator: " ").joined(separator: " ") + " "
    }

    static func normalize(_ text: String) -> String {
        let folded = cleanTitle(text).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en"))
        let mapped = folded.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? Character($0) : " " }
        return String(mapped).split(separator: " ").joined(separator: " ")
    }
}

struct LyricLine: Identifiable, Hashable {
    let id: Int
    let time: Double?
    let text: String
}

struct Lyrics {
    let lines: [LyricLine]
    let isSynced: Bool
    let isInstrumental: Bool
}

struct CatalogService {
    private struct Response: Decodable {
        let results: [Item]
    }

    private struct Item: Decodable {
        let trackId: Int?
        let trackName: String?
        let artistName: String?
        let collectionName: String?
        let artworkUrl100: String?
        let previewUrl: String?
        let trackTimeMillis: Int?
    }

    func search(_ term: String, limit: Int = 25) async throws -> [Track] {
        try await items(for: term, limit: limit).compactMap(track(from:))
    }

    private static let alternateVersions = [
        "karaoke", "instrumental", "tribute", "cover", "covers", "originally performed", "made famous",
        "in the style of", "lullaby", "8 bit", "piano version", "backing track", "remix", "live",
        "acoustic", "sped up", "slowed", "nightcore", "workout", "cover version"
    ]

    func previewURL(for track: Track) async -> URL? {
        if let previewURL = track.previewURL { return previewURL }
        let query = "\(track.primaryArtist) \(TextMatching.cleanTitle(track.title))"
        guard let results = try? await items(for: query, limit: 25) else { return nil }
        let title = TextMatching.normalize(track.title)
        let artist = TextMatching.normalize(track.primaryArtist)
        let wanted = TextMatching.words("\(track.title) \(track.album)")
        var best: (score: Double, url: URL)?
        for item in results {
            guard let preview = item.previewUrl.flatMap(URL.init(string:)) else { continue }
            let described = TextMatching.words([item.trackName, item.collectionName, item.artistName].compactMap { $0 }.joined(separator: " "))
            let isAlternate = Self.alternateVersions.contains { marker in
                described.contains(" \(marker) ") && !wanted.contains(" \(marker) ")
            }
            guard !isAlternate else { continue }
            let itemTitle = TextMatching.normalize(item.trackName ?? "")
            let itemArtist = TextMatching.normalize(item.artistName ?? "")
            var score = 0.0
            if itemTitle == title {
                score += 3
            } else if !itemTitle.isEmpty && (itemTitle.contains(title) || title.contains(itemTitle)) {
                score += 1.5
            } else {
                continue
            }
            if itemArtist == artist {
                score += 3
            } else if !itemArtist.isEmpty && (itemArtist.contains(artist) || artist.contains(itemArtist)) {
                score += 2
            } else {
                continue
            }
            if let millis = item.trackTimeMillis, track.durationMs > 0 {
                let difference = abs(millis - track.durationMs)
                if difference < 4000 {
                    score += 1.5
                } else if difference > 20000 {
                    score -= 2
                }
            }
            if score >= 4, score > (best?.score ?? 0) {
                best = (score, preview)
            }
        }
        return best?.url
    }

    private func items(for term: String, limit: Int) async throws -> [Item] {
        var components = URLComponents(string: "https://itunes.apple.com/search")!
        components.queryItems = [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: String(limit))
        ]
        let (data, _) = try await URLSession.shared.data(from: components.url!)
        return try JSONDecoder().decode(Response.self, from: data).results
    }

    private func track(from item: Item) -> Track? {
        guard let id = item.trackId, let title = item.trackName else { return nil }
        let artwork = item.artworkUrl100.map { $0.replacingOccurrences(of: "100x100bb", with: "600x600bb") }
        return Track(
            id: "catalog:\(id)",
            title: title,
            artist: item.artistName ?? "",
            album: item.collectionName ?? "",
            artworkURL: artwork.flatMap(URL.init(string:)),
            durationMs: item.trackTimeMillis ?? 0,
            spotifyURI: nil,
            spotifyURL: nil,
            previewURL: item.previewUrl.flatMap(URL.init(string:)),
            source: .catalog
        )
    }
}

struct LyricsService {
    private struct Record: Decodable {
        let instrumental: Bool?
        let plainLyrics: String?
        let syncedLyrics: String?
    }

    func lyrics(for track: Track) async throws -> Lyrics? {
        var components = URLComponents(string: "https://lrclib.net/api/get")!
        var query = [
            URLQueryItem(name: "artist_name", value: track.primaryArtist),
            URLQueryItem(name: "track_name", value: TextMatching.cleanTitle(track.title))
        ]
        if !track.album.isEmpty {
            query.append(URLQueryItem(name: "album_name", value: track.album))
        }
        if track.durationMs > 0 {
            query.append(URLQueryItem(name: "duration", value: String(track.durationMs / 1000)))
        }
        components.queryItems = query
        if let record: Record = try await fetch(components.url!), let lyrics = parse(record) {
            return lyrics
        }

        var search = URLComponents(string: "https://lrclib.net/api/search")!
        search.queryItems = [
            URLQueryItem(name: "track_name", value: TextMatching.cleanTitle(track.title)),
            URLQueryItem(name: "artist_name", value: track.primaryArtist)
        ]
        guard let records: [Record] = try await fetch(search.url!) else { return nil }
        let preferred = records.first { $0.syncedLyrics?.isEmpty == false } ?? records.first { $0.plainLyrics?.isEmpty == false }
        return preferred.flatMap(parse)
    }

    private func fetch<T: Decodable>(_ url: URL) async throws -> T? {
        var request = URLRequest(url: url)
        request.setValue("Riff/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func parse(_ record: Record) -> Lyrics? {
        if record.instrumental == true {
            return Lyrics(lines: [], isSynced: false, isInstrumental: true)
        }
        if let synced = record.syncedLyrics, !synced.isEmpty {
            let lines = LyricsService.parseSynced(synced)
            if !lines.isEmpty {
                return Lyrics(lines: lines, isSynced: true, isInstrumental: false)
            }
        }
        if let plain = record.plainLyrics, !plain.isEmpty {
            let lines = plain.components(separatedBy: .newlines).enumerated().map {
                LyricLine(id: $0.offset, time: nil, text: $0.element.trimmingCharacters(in: .whitespaces))
            }
            return Lyrics(lines: lines, isSynced: false, isInstrumental: false)
        }
        return nil
    }

    static func parseSynced(_ text: String) -> [LyricLine] {
        var entries: [(time: Double, text: String)] = []
        for raw in text.components(separatedBy: .newlines) {
            var line = Substring(raw)
            var times: [Double] = []
            while line.hasPrefix("["), let close = line.firstIndex(of: "]") {
                let tag = line[line.index(after: line.startIndex)..<close]
                let parts = tag.split(separator: ":")
                if parts.count == 2, let minutes = Double(parts[0]), let seconds = Double(parts[1]) {
                    times.append(minutes * 60 + seconds)
                }
                line = line[line.index(after: close)...]
            }
            let content = line.trimmingCharacters(in: .whitespaces)
            for time in times {
                entries.append((time: time, text: content))
            }
        }
        return entries
            .sorted { $0.time < $1.time }
            .enumerated()
            .map { LyricLine(id: $0.offset, time: $0.element.time, text: $0.element.text) }
    }
}

enum AudioDownloader {
    static func download(_ url: URL) async throws -> URL {
        let (temporary, _) = try await URLSession.shared.download(from: url)
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(url.pathExtension.isEmpty ? "m4a" : url.pathExtension)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: temporary, to: destination)
        return destination
    }
}
