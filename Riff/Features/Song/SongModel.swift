import Foundation
import Observation

@MainActor
@Observable
final class SongModel {
    enum Phase {
        case loading
        case ready
        case unavailable
        case failed
    }

    enum LyricsPhase {
        case loading
        case ready(Lyrics)
        case missing
        case failed
    }

    private struct CachedAnalysis {
        let analysis: SongAnalysis
        let preview: URL
    }

    let track: Track
    var phase: Phase = .loading
    var analysis: SongAnalysis?
    var options: [PlayingOption] = []
    var selectedOptionID: String?
    var previewURL: URL?
    var lyricsPhase: LyricsPhase = .loading
    var strumIndex = 0

    private static var cache: [String: CachedAnalysis] = [:]

    init(track: Track) {
        self.track = track
    }

    var selectedOption: PlayingOption? {
        options.first { $0.id == selectedOptionID } ?? options.first
    }

    func load() async {
        let lyricsTask = Task { await loadLyrics() }
        await loadAnalysis()
        await lyricsTask.value
    }

    func reload() async {
        Self.cache[track.id] = nil
        await loadAnalysis()
    }

    private func loadAnalysis() async {
        if let sheet = SongBook.match(track) {
            apply(sheet.analysis, preview: nil)
            previewURL = await CatalogService().previewURL(for: track)
            return
        }
        if let cached = Self.cache[track.id] {
            apply(cached.analysis, preview: cached.preview)
            return
        }
        phase = .loading
        guard let preview = await CatalogService().previewURL(for: track) else {
            phase = .unavailable
            return
        }
        previewURL = preview
        do {
            let file = try await AudioDownloader.download(preview)
            let result = try await Task.detached(priority: .userInitiated) {
                try SongAnalyzer.analyze(fileURL: file)
            }.value
            try? FileManager.default.removeItem(at: file)
            Self.cache[track.id] = CachedAnalysis(analysis: result, preview: preview)
            apply(result, preview: preview)
        } catch {
            phase = .failed
        }
    }

    private func apply(_ result: SongAnalysis, preview: URL?) {
        analysis = result
        if let preview {
            previewURL = preview
        }
        options = Arranger.options(for: result.chords, key: result.key, preferredCapo: result.capo)
        if selectedOptionID == nil || !options.contains(where: { $0.id == selectedOptionID }) {
            selectedOptionID = options.first?.id
        }
        phase = result.chords.isEmpty ? .failed : .ready
    }

    private func loadLyrics() async {
        lyricsPhase = .loading
        do {
            if let lyrics = try await LyricsService().lyrics(for: track) {
                lyricsPhase = .ready(lyrics)
            } else {
                lyricsPhase = .missing
            }
        } catch {
            lyricsPhase = .failed
        }
    }
}
