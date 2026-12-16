import Foundation
import Observation
import CryptoKit
import Security
import AuthenticationServices
import SwiftUI

struct PlaybackSnapshot {
    let trackID: String?
    let isPlaying: Bool
    let progress: Double
    let fetchedAt: Date
    let track: Track?
}

enum SpotifyError: LocalizedError {
    case missingClientID
    case authorizationFailed
    case notConnected
    case sessionExpired
    case noActiveDevice
    case premiumRequired
    case server(Int)

    var errorDescription: String? {
        switch self {
        case .missingClientID: return "spotify.error.clientID".localized
        case .authorizationFailed: return "spotify.error.auth".localized
        case .notConnected: return "spotify.error.notConnected".localized
        case .sessionExpired: return "spotify.error.expired".localized
        case .noActiveDevice: return "spotify.error.device".localized
        case .premiumRequired: return "spotify.error.premium".localized
        case .server: return "spotify.error.generic".localized
        }
    }
}

@MainActor
@Observable
final class SpotifyService {
    struct Profile: Equatable {
        let name: String
        let imageURL: URL?
    }

    private struct Tokens: Codable {
        var accessToken: String
        var refreshToken: String
        var expiresAt: Date
    }

    private struct TokenResponse: Decodable {
        let accessToken: String
        let refreshToken: String?
        let expiresIn: Double
    }

    static let redirectURI = "riff://callback"
    static let callbackScheme = "riff"
    static let scopes = [
        "user-read-private",
        "user-top-read",
        "user-read-recently-played",
        "user-library-read",
        "user-read-playback-state",
        "user-modify-playback-state",
        "user-read-currently-playing"
    ]

    private(set) var isConnected = false
    private(set) var profile: Profile?
    var customClientID: String {
        didSet { UserDefaults.standard.set(customClientID, forKey: Self.clientIDKey) }
    }

    @ObservationIgnored private var tokens: Tokens?
    @ObservationIgnored private var refreshTask: Task<Tokens, Error>?

    private static let clientIDKey = "spotify.customClientID"
    private static let tokenAccount = "spotify.tokens"

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    init() {
        customClientID = UserDefaults.standard.string(forKey: Self.clientIDKey) ?? ""
        if let data = Keychain.load(account: Self.tokenAccount), let stored = try? JSONDecoder().decode(Tokens.self, from: data) {
            tokens = stored
            isConnected = true
            Task { await self.loadProfile() }
        }
    }

    var bundledClientID: String {
        let value = (Bundle.main.object(forInfoDictionaryKey: "SpotifyClientID") as? String ?? "").trimmingCharacters(in: .whitespaces)
        return value.hasPrefix("$") ? "" : value
    }

    var clientID: String {
        let custom = customClientID.trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? bundledClientID : custom
    }

    var hasClientID: Bool { !clientID.isEmpty }

    func connect(using session: WebAuthenticationSession) async throws {
        guard hasClientID else { throw SpotifyError.missingClientID }
        let verifier = Self.makeVerifier()
        let state = UUID().uuidString
        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: Self.challenge(for: verifier)),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "scope", value: Self.scopes.joined(separator: " "))
        ]
        guard let url = components.url else { throw SpotifyError.authorizationFailed }
        let callback = try await session.authenticate(using: url, callbackURLScheme: Self.callbackScheme)
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard items.first(where: { $0.name == "state" })?.value == state,
              let code = items.first(where: { $0.name == "code" })?.value
        else { throw SpotifyError.authorizationFailed }

        let received = try await requestTokens([
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": Self.redirectURI,
            "client_id": clientID,
            "code_verifier": verifier
        ])
        store(received)
        await loadProfile()
    }

    func disconnect() {
        tokens = nil
        profile = nil
        isConnected = false
        Keychain.delete(account: Self.tokenAccount)
    }

    func loadProfile() async {
        struct Me: Decodable {
            struct Image: Decodable { let url: String }
            let displayName: String?
            let id: String
            let images: [Image]?
        }
        guard let result = try? await send("/me"),
              result.1 == 200,
              let me = try? decoder.decode(Me.self, from: result.0)
        else { return }
        profile = Profile(name: me.displayName ?? me.id, imageURL: me.images?.first.flatMap { URL(string: $0.url) })
    }

    func search(_ query: String) async throws -> [Track] {
        struct Response: Decodable {
            struct Page: Decodable { let items: [TrackObject] }
            let tracks: Page
        }
        let (data, status) = try await send("/search", query: [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "type", value: "track"),
            URLQueryItem(name: "limit", value: "10")
        ])
        try check(status)
        return try decoder.decode(Response.self, from: data).tracks.items.compactMap(\.track)
    }

    func topTracks() async throws -> [Track] {
        struct Response: Decodable { let items: [TrackObject] }
        let (data, status) = try await send("/me/top/tracks", query: [
            URLQueryItem(name: "limit", value: "20"),
            URLQueryItem(name: "time_range", value: "short_term")
        ])
        try check(status)
        return try decoder.decode(Response.self, from: data).items.compactMap(\.track)
    }

    func recentlyPlayed() async throws -> [Track] {
        struct Response: Decodable {
            struct Item: Decodable { let track: TrackObject }
            let items: [Item]
        }
        let (data, status) = try await send("/me/player/recently-played", query: [URLQueryItem(name: "limit", value: "20")])
        try check(status)
        var seen = Set<String>()
        return try decoder.decode(Response.self, from: data).items
            .compactMap(\.track.track)
            .filter { seen.insert($0.id).inserted }
    }

    func savedTracks() async throws -> [Track] {
        struct Response: Decodable {
            struct Item: Decodable { let track: TrackObject }
            let items: [Item]
        }
        let (data, status) = try await send("/me/tracks", query: [URLQueryItem(name: "limit", value: "20")])
        try check(status)
        return try decoder.decode(Response.self, from: data).items.compactMap(\.track.track)
    }

    func playback() async throws -> PlaybackSnapshot? {
        struct Response: Decodable {
            let isPlaying: Bool
            let progressMs: Int?
            let item: TrackObject?
        }
        let (data, status) = try await send("/me/player/currently-playing")
        if status == 204 || data.isEmpty { return nil }
        try check(status)
        let response = try decoder.decode(Response.self, from: data)
        let track = response.item?.track
        return PlaybackSnapshot(
            trackID: track?.id,
            isPlaying: response.isPlaying,
            progress: Double(response.progressMs ?? 0) / 1000,
            fetchedAt: Date(),
            track: track
        )
    }

    func play(_ track: Track) async throws {
        guard let uri = track.spotifyURI else { throw SpotifyError.notConnected }
        let body = try JSONSerialization.data(withJSONObject: ["uris": [uri]])
        let (_, status) = try await send("/me/player/play", method: "PUT", body: body)
        try checkPlayback(status)
    }

    func resume() async throws {
        let (_, status) = try await send("/me/player/play", method: "PUT", body: Data())
        try checkPlayback(status)
    }

    func pause() async throws {
        let (_, status) = try await send("/me/player/pause", method: "PUT", body: Data())
        try checkPlayback(status)
    }

    private func check(_ status: Int) throws {
        guard (200..<300).contains(status) else { throw SpotifyError.server(status) }
    }

    private func checkPlayback(_ status: Int) throws {
        switch status {
        case 200..<300: return
        case 404: throw SpotifyError.noActiveDevice
        case 403: throw SpotifyError.premiumRequired
        default: throw SpotifyError.server(status)
        }
    }

    private func send(_ path: String, method: String = "GET", query: [URLQueryItem] = [], body: Data? = nil) async throws -> (Data, Int) {
        let token = try await accessToken()
        var components = URLComponents(string: "https://api.spotify.com/v1" + path)!
        if !query.isEmpty {
            components.queryItems = query
        }
        var request = URLRequest(url: components.url!)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 {
            tokens?.expiresAt = .distantPast
            throw SpotifyError.sessionExpired
        }
        return (data, status)
    }

    private func accessToken() async throws -> String {
        guard let current = tokens else { throw SpotifyError.notConnected }
        if current.expiresAt > Date() { return current.accessToken }
        if let refreshTask {
            return try await refreshTask.value.accessToken
        }
        let task = Task { () throws -> Tokens in
            try await self.requestTokens([
                "grant_type": "refresh_token",
                "refresh_token": current.refreshToken,
                "client_id": self.clientID
            ])
        }
        refreshTask = task
        defer { refreshTask = nil }
        do {
            let refreshed = try await task.value
            store(refreshed)
            return refreshed.accessToken
        } catch SpotifyError.authorizationFailed {
            disconnect()
            throw SpotifyError.sessionExpired
        }
    }

    private func requestTokens(_ parameters: [String: String]) async throws -> Tokens {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.formEncode(parameters).data(using: .utf8)
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            if (400..<500).contains(status) { throw SpotifyError.authorizationFailed }
            throw SpotifyError.server(status)
        }
        let decoded = try decoder.decode(TokenResponse.self, from: data)
        return Tokens(
            accessToken: decoded.accessToken,
            refreshToken: decoded.refreshToken ?? tokens?.refreshToken ?? "",
            expiresAt: Date().addingTimeInterval(decoded.expiresIn - 60)
        )
    }

    private func store(_ newTokens: Tokens) {
        tokens = newTokens
        isConnected = true
        if let data = try? JSONEncoder().encode(newTokens) {
            Keychain.save(data, account: Self.tokenAccount)
        }
    }

    private static func makeVerifier() -> String {
        let characters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return String((0..<64).map { _ in characters.randomElement()! })
    }

    private static func challenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func formEncode(_ parameters: [String: String]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return parameters.map { key, value in
            let encodedKey = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let encodedValue = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
            return "\(encodedKey)=\(encodedValue)"
        }
        .joined(separator: "&")
    }
}

private struct TrackObject: Decodable {
    struct Artist: Decodable { let name: String }
    struct Image: Decodable {
        let url: String
        let width: Int?
    }
    struct Album: Decodable {
        let name: String
        let images: [Image]?
    }

    let id: String?
    let name: String
    let uri: String?
    let durationMs: Int?
    let artists: [Artist]?
    let album: Album?
    let externalUrls: [String: String]?
    let previewUrl: String?

    var track: Track? {
        guard let id else { return nil }
        let images = album?.images ?? []
        let artwork = images.sorted { ($0.width ?? 0) > ($1.width ?? 0) }.first { ($0.width ?? 640) <= 700 } ?? images.first
        return Track(
            id: "spotify:\(id)",
            title: name,
            artist: (artists ?? []).map(\.name).joined(separator: ", "),
            album: album?.name ?? "",
            artworkURL: artwork.flatMap { URL(string: $0.url) },
            durationMs: durationMs ?? 0,
            spotifyURI: uri ?? "spotify:track:\(id)",
            spotifyURL: externalUrls?["spotify"].flatMap(URL.init(string:)) ?? URL(string: "https://open.spotify.com/track/\(id)"),
            previewURL: previewUrl.flatMap(URL.init(string:)),
            source: .spotify
        )
    }
}

enum Keychain {
    private static let service = "app.riff.guitar"

    static func save(_ data: Data, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func load(account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

@MainActor
@Observable
final class LibraryStore {
    private(set) var recent: [Track] = []
    private(set) var favorites: [Track] = []

    private static let recentKey = "library.recent"
    private static let favoritesKey = "library.favorites"

    init() {
        recent = Self.read(Self.recentKey)
        favorites = Self.read(Self.favoritesKey)
    }

    func record(_ track: Track) {
        recent.removeAll { $0.id == track.id }
        recent.insert(track, at: 0)
        if recent.count > 30 {
            recent.removeLast(recent.count - 30)
        }
        Self.write(recent, key: Self.recentKey)
    }

    func isFavorite(_ track: Track) -> Bool {
        favorites.contains { $0.id == track.id }
    }

    func toggleFavorite(_ track: Track) {
        if isFavorite(track) {
            favorites.removeAll { $0.id == track.id }
        } else {
            favorites.insert(track, at: 0)
        }
        Self.write(favorites, key: Self.favoritesKey)
    }

    func clearHistory() {
        recent = []
        Self.write(recent, key: Self.recentKey)
    }

    private static func read(_ key: String) -> [Track] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([Track].self, from: data)) ?? []
    }

    private static func write(_ tracks: [Track], key: String) {
        if let data = try? JSONEncoder().encode(tracks) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
