import SwiftUI
import UIKit
import AuthenticationServices

enum SpotifyBrand {
    static let green = Color(red: 0.11, green: 0.73, blue: 0.33)
}

struct SpotifyConnectButton: View {
    @Environment(SpotifyService.self) private var spotify
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    @State private var isConnecting = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 10) {
            Button {
                Task { await connect() }
            } label: {
                HStack(spacing: 10) {
                    if isConnecting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "link")
                    }
                    Text("spotify.connect".localized)
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(SpotifyBrand.green, in: Capsule())
            }
            .buttonStyle(PressableStyle())
            .disabled(isConnecting)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func connect() async {
        isConnecting = true
        errorMessage = nil
        defer { isConnecting = false }
        do {
            try await spotify.connect(using: webAuthenticationSession)
            Haptics.success()
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct SpotifyAccountBadge: View {
    @Environment(SpotifyService.self) private var spotify
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(SpotifyBrand.green.opacity(0.2))
                if let url = spotify.profile?.imageURL {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        }
                    }
                } else {
                    Image(systemName: "person.fill")
                        .foregroundStyle(SpotifyBrand.green)
                }
            }
            .frame(width: 46, height: 46)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("spotify.connected".localized)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SpotifyBrand.green)
                Text(spotify.profile?.name ?? "Spotify")
                    .font(.headline)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(SpotifyBrand.green)
        }
        .padding(16)
        .surface()
    }
}

struct SpotifyDeveloperCard: View {
    @Environment(SpotifyService.self) private var spotify
    @Environment(AppSettings.self) private var settings
    @Environment(\.openURL) private var openURL

    @State private var copied = false

    var body: some View {
        @Bindable var spotify = spotify
        VStack(alignment: .leading, spacing: 14) {
            Text("spotify.developer.body".localized)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 10) {
                step(1, "spotify.developer.step1".localized)
                step(2, "spotify.developer.step2".localized)
                step(3, "spotify.developer.step3".localized)
            }

            HStack {
                Text(SpotifyService.redirectURI)
                    .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                Spacer()
                Button {
                    UIPasteboard.general.string = SpotifyService.redirectURI
                    Haptics.success()
                    copied = true
                } label: {
                    Label(copied ? "common.copied".localized : "common.copy".localized, systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(SoftButtonStyle(tint: settings.accent.color))
            }
            .padding(12)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            TextField("spotify.developer.placeholder".localized, text: $spotify.customClientID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(.subheadline, design: .monospaced))
                .padding(12)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            if !spotify.bundledClientID.isEmpty {
                Label("spotify.developer.bundled".localized, systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                if let url = URL(string: "https://developer.spotify.com/dashboard") {
                    openURL(url)
                }
            } label: {
                Label("spotify.developer.open".localized, systemImage: "arrow.up.right.square")
                    .frame(maxWidth: .infinity)
            }
            .secondaryButton()
        }
        .padding(18)
        .surface()
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(settings.accent.color, in: Circle())
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
