import Foundation
import Observation
import UIKit

struct AppRelease: Identifiable, Equatable {
    let version: String
    let build: Int
    let notes: String
    let releaseURL: URL?
    let ipaURL: URL?
    let hasSignedBuild: Bool

    var id: Int { build }
}

enum Installer: String, CaseIterable, Identifiable {
    case direct
    case altStore
    case sideStore
    case trollStore

    var id: String { rawValue }

    var name: String {
        switch self {
        case .direct: return ""
        case .altStore: return "AltStore"
        case .sideStore: return "SideStore"
        case .trollStore: return "TrollStore"
        }
    }

    var scheme: String? {
        switch self {
        case .direct: return nil
        case .altStore: return "altstore"
        case .sideStore: return "sidestore"
        case .trollStore: return "apple-magnifier"
        }
    }
}

@MainActor
@Observable
final class UpdateService {
    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case available
        case failed
    }

    private(set) var status: Status = .idle
    private(set) var latest: AppRelease?
    var presented: AppRelease?

    var autoCheck: Bool {
        didSet { UserDefaults.standard.set(autoCheck, forKey: Self.autoCheckKey) }
    }

    private static let autoCheckKey = "updates.auto"
    private static let lastCheckKey = "updates.lastCheck"
    private static let skippedKey = "updates.skipped"

    init() {
        autoCheck = UserDefaults.standard.object(forKey: Self.autoCheckKey) as? Bool ?? true
    }

    var currentBuild: Int {
        Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") ?? 0
    }

    var repository: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "RiffRepository") as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        guard trimmed.contains("/"), !trimmed.hasPrefix("$") else { return nil }
        return trimmed
    }

    var isAvailable: Bool { repository != nil }

    var siteURL: URL? {
        guard let repository else { return nil }
        let parts = repository.split(separator: "/", maxSplits: 1)
        guard parts.count == 2 else { return nil }
        return URL(string: "https://\(parts[0].lowercased()).github.io/\(parts[1])/")
    }

    func checkOnLaunch() async {
        guard autoCheck, isAvailable else { return }
        let last = UserDefaults.standard.double(forKey: Self.lastCheckKey)
        guard Date().timeIntervalSince1970 - last > 4 * 3600 else { return }
        await check(userInitiated: false)
    }

    func check(userInitiated: Bool) async {
        guard let repository else { return }
        status = .checking
        do {
            let release = try await fetchLatest(repository)
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.lastCheckKey)
            latest = release
            if release.build > currentBuild {
                status = .available
                let skipped = UserDefaults.standard.integer(forKey: Self.skippedKey)
                if userInitiated || release.build != skipped {
                    presented = release
                }
            } else {
                status = .upToDate
            }
        } catch {
            status = .failed
        }
    }

    func skip(_ release: AppRelease) {
        UserDefaults.standard.set(release.build, forKey: Self.skippedKey)
        presented = nil
    }

    func installers(for release: AppRelease) -> [Installer] {
        Installer.allCases.filter { installer in
            if installer == .direct {
                return release.hasSignedBuild && siteURL != nil
            }
            guard let scheme = installer.scheme, let probe = URL(string: "\(scheme)://") else { return false }
            return UIApplication.shared.canOpenURL(probe)
        }
    }

    func link(for installer: Installer, release: AppRelease) -> URL? {
        if installer == .direct {
            guard let manifest = siteURL?.appendingPathComponent("manifest.plist") else { return nil }
            return URL(string: "itms-services://?action=download-manifest&url=" + Self.encode(manifest.absoluteString))
        }
        guard let scheme = installer.scheme, let ipa = release.ipaURL ?? siteURL?.appendingPathComponent("Riff.ipa") else { return nil }
        return URL(string: "\(scheme)://install?url=" + Self.encode(ipa.absoluteString))
    }

    private static func encode(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private func fetchLatest(_ repository: String) async throws -> AppRelease {
        struct Response: Decodable {
            struct Asset: Decodable {
                let name: String
                let browserDownloadUrl: String
            }
            let tagName: String
            let body: String?
            let htmlUrl: String?
            let assets: [Asset]
        }

        guard let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Riff", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let decoded = try decoder.decode(Response.self, from: data)

        let tag = decoded.tagName.hasPrefix("v") ? String(decoded.tagName.dropFirst()) : decoded.tagName
        let parts = tag.split(separator: "-")
        guard let last = parts.last, let build = Int(last) else { throw URLError(.cannotParseResponse) }
        let version = parts.dropLast().joined(separator: "-")
        let notes = (decoded.body ?? "")
            .components(separatedBy: "\n---")
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let unsigned = decoded.assets.first { $0.name.hasSuffix(".ipa") && !$0.name.contains("signed") }
        let signed = decoded.assets.contains { $0.name.hasSuffix(".ipa") && $0.name.contains("signed") }

        return AppRelease(
            version: version.isEmpty ? tag : version,
            build: build,
            notes: notes,
            releaseURL: decoded.htmlUrl.flatMap(URL.init(string:)),
            ipaURL: unsigned.flatMap { URL(string: $0.browserDownloadUrl) },
            hasSignedBuild: signed
        )
    }
}
