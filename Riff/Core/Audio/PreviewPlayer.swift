import AVFoundation
import Observation

@MainActor
@Observable
final class PreviewPlayer {
    private(set) var isPlaying = false
    private(set) var currentTime: Double = 0
    private(set) var duration: Double = 30
    private(set) var loadedURL: URL?

    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var timeObserver: Any?
    @ObservationIgnored private var endObserver: NSObjectProtocol?

    var progress: Double {
        duration > 0 ? min(1, currentTime / duration) : 0
    }

    func toggle(_ url: URL) {
        if isPlaying && loadedURL == url {
            pause()
        } else {
            play(url)
        }
    }

    func play(_ url: URL, from start: Double? = nil) {
        try? AudioSession.activateForPlayback()
        if loadedURL != url {
            load(url)
        }
        if let start {
            seek(to: start)
        }
        player?.play()
        isPlaying = true
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func seek(to seconds: Double) {
        player?.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = seconds
    }

    func stop() {
        pause()
        teardown()
    }

    private func load(_ url: URL) {
        teardown()
        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.05, preferredTimescale: 600), queue: .main) { [weak self] time in
            MainActor.assumeIsolated {
                self?.tick(time)
            }
        }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.finish()
            }
        }
        player = newPlayer
        loadedURL = url
        currentTime = 0
    }

    private func tick(_ time: CMTime) {
        currentTime = time.seconds.isFinite ? time.seconds : 0
        if let total = player?.currentItem?.duration.seconds, total.isFinite, total > 0 {
            duration = total
        }
    }

    private func finish() {
        isPlaying = false
        player?.seek(to: .zero)
        currentTime = 0
    }

    private func teardown() {
        if let timeObserver {
            player?.removeTimeObserver(timeObserver)
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        timeObserver = nil
        endObserver = nil
        player = nil
        loadedURL = nil
        isPlaying = false
    }
}

@MainActor
@Observable
final class PlaybackClock {
    private(set) var snapshot: PlaybackSnapshot?

    func follow(_ spotify: SpotifyService) async {
        while !Task.isCancelled {
            if spotify.isConnected {
                snapshot = try? await spotify.playback()
            } else {
                snapshot = nil
            }
            try? await Task.sleep(for: .seconds(2))
        }
    }

    func matches(_ track: Track) -> Bool {
        guard let current = snapshot?.track else { return false }
        if current.id == track.id { return true }
        return TextMatching.normalize(current.title) == TextMatching.normalize(track.title)
            && TextMatching.normalize(current.primaryArtist) == TextMatching.normalize(track.primaryArtist)
    }

    func isPlaying(_ track: Track) -> Bool {
        matches(track) && snapshot?.isPlaying == true
    }

    func position(for track: Track, at date: Date) -> Double? {
        guard let snapshot, matches(track) else { return nil }
        if snapshot.isPlaying {
            return snapshot.progress + date.timeIntervalSince(snapshot.fetchedAt)
        }
        return snapshot.progress
    }
}
