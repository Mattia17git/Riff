import SwiftUI
import Observation

@MainActor
@Observable
final class DiscoverModel {
    var nowPlaying: Track?
    var topTracks: [Track] = []
    var recentTracks: [Track] = []
    var likedTracks: [Track] = []
    var results: [Track] = []
    var isSearching = false
    var searchFailed = false

    private let catalog = CatalogService()

    func loadHome(_ spotify: SpotifyService) async {
        guard spotify.isConnected else {
            nowPlaying = nil
            topTracks = []
            recentTracks = []
            likedTracks = []
            return
        }
        nowPlaying = (try? await spotify.playback())?.track
        topTracks = (try? await spotify.topTracks()) ?? []
        recentTracks = (try? await spotify.recentlyPlayed()) ?? []
        likedTracks = (try? await spotify.savedTracks()) ?? []
    }

    func search(_ query: String, spotify: SpotifyService) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            results = []
            return
        }
        isSearching = true
        searchFailed = false
        defer { isSearching = false }
        if spotify.isConnected, let found = try? await spotify.search(trimmed), !found.isEmpty {
            results = found
            return
        }
        do {
            results = try await catalog.search(trimmed)
        } catch {
            if !Task.isCancelled {
                searchFailed = true
                results = []
            }
        }
    }
}

struct DiscoverView: View {
    @Environment(SpotifyService.self) private var spotify
    @Environment(LibraryStore.self) private var library
    @Environment(AppSettings.self) private var settings

    @State private var model = DiscoverModel()
    @State private var query = ""
    @State private var path = NavigationPath()

    private let suggestions = ["Wonderwall", "Wish You Were Here", "Let It Be", "Hotel California", "Knockin' on Heaven's Door", "Riptide", "Perfect", "Zombie"]

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                ThemedBackground()
                ScrollView {
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        home
                    } else {
                        results
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("tab.discover".localized)
            .searchable(text: $query, prompt: "discover.search.prompt".localized)
            .task(id: query) {
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                await model.search(query, spotify: spotify)
            }
            .task(id: spotify.isConnected) {
                await model.loadHome(spotify)
            }
            .refreshable {
                await model.loadHome(spotify)
            }
            .navigationDestination(for: Track.self) { track in
                SongView(track: track)
            }
        }
    }

    private var home: some View {
        LazyVStack(alignment: .leading, spacing: 28) {
            greeting
                .padding(.horizontal, 20)

            if spotify.isConnected {
                if let nowPlaying = model.nowPlaying {
                    NavigationLink(value: nowPlaying) {
                        NowPlayingCard(track: nowPlaying)
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.horizontal, 20)
                }
            } else {
                ConnectSpotifyCard()
                    .padding(.horizontal, 20)
            }

            if !library.recent.isEmpty {
                TrackShelf(title: "discover.recent".localized, tracks: library.recent)
            }
            if !library.favorites.isEmpty {
                TrackShelf(title: "discover.favorites".localized, tracks: library.favorites)
            }
            if !model.topTracks.isEmpty {
                TrackShelf(title: "discover.top".localized, tracks: model.topTracks)
            }
            if !model.recentTracks.isEmpty {
                TrackShelf(title: "discover.recentlyPlayed".localized, tracks: model.recentTracks)
            }
            if !model.likedTracks.isEmpty {
                TrackShelf(title: "discover.liked".localized, tracks: model.likedTracks)
            }

            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "discover.try".localized, subtitle: "discover.try.subtitle".localized)
                FlowLayout(spacing: 8) {
                    ForEach(suggestions, id: \.self) { suggestion in
                        Chip(title: suggestion, isSelected: false) {
                            query = suggestion
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 12)
        .padding(.bottom, 24)
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("discover.headline".localized)
                .font(.title2.weight(.bold))
        }
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let key: String
        switch hour {
        case 5..<12: key = "discover.greeting.morning"
        case 12..<18: key = "discover.greeting.afternoon"
        default: key = "discover.greeting.evening"
        }
        if let name = spotify.profile?.name.components(separatedBy: " ").first, !name.isEmpty {
            return key.localized + ", " + name
        }
        return key.localized
    }

    @ViewBuilder
    private var results: some View {
        LazyVStack(spacing: 10) {
            if model.isSearching && model.results.isEmpty {
                ProgressView()
                    .padding(.top, 60)
            } else if model.searchFailed {
                StatusCard(systemImage: "wifi.exclamationmark", title: "discover.error.title".localized, message: "discover.error.body".localized)
                    .padding(.top, 20)
            } else if model.results.isEmpty && !model.isSearching {
                StatusCard(systemImage: "magnifyingglass", title: "discover.empty.title".localized, message: "discover.empty.body".localized)
                    .padding(.top, 20)
            } else {
                ForEach(model.results) { track in
                    NavigationLink(value: track) {
                        TrackRow(track: track)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct NowPlayingCard: View {
    let track: Track

    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 14) {
            ArtworkView(url: track.artworkURL, cornerRadius: 14)
                .frame(width: 72, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                Label("discover.nowPlaying".localized, systemImage: "waveform")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SpotifyBrand.green)
                    .symbolEffect(.variableColor.iterative, options: .repeating)
                Text(track.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "guitars.fill")
                .font(.title3)
                .foregroundStyle(settings.accent.color)
        }
        .padding(14)
        .surface(interactive: true)
        .foregroundStyle(Color.primary)
    }
}

private struct ConnectSpotifyCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "music.note.house.fill")
                    .font(.title2)
                    .foregroundStyle(SpotifyBrand.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("discover.connect.title".localized)
                        .font(.headline)
                    Text("discover.connect.body".localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            SpotifyConnectButton()
        }
        .padding(18)
        .surface()
    }
}

struct TrackShelf: View {
    let title: String
    let tracks: [Track]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: title)
                .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(tracks) { track in
                        NavigationLink(value: track) {
                            TrackCard(track: track)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.horizontal, 20)
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
        }
    }
}

private struct TrackCard: View {
    let track: Track

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ArtworkView(url: track.artworkURL, cornerRadius: 18)
                .frame(width: 148, height: 148)
                .shadow(color: Color.black.opacity(0.18), radius: 10, y: 6)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(track.artist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 148, alignment: .leading)
        }
        .foregroundStyle(Color.primary)
    }
}

struct TrackRow: View {
    let track: Track

    var body: some View {
        HStack(spacing: 14) {
            ArtworkView(url: track.artworkURL, cornerRadius: 12)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.body.weight(.semibold))
                    .lineLimit(1)
                Text(track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if track.durationMs > 0 {
                Text(track.durationText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.forward")
                .font(.caption.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(10)
        .surface(cornerRadius: 18, interactive: true)
        .foregroundStyle(Color.primary)
    }
}
