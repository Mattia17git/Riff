import SwiftUI

struct UpdateSheet: View {
    let release: AppRelease

    @Environment(UpdateService.self) private var updates
    @Environment(\.openURL) private var openURL

    var body: some View {
        let installers = updates.installers(for: release)
        ScrollView {
            VStack(spacing: 18) {
                RiffLogo(size: 72)
                    .padding(.top, 28)
                Text("update.title".localized)
                    .font(.title2.weight(.bold))
                Text("update.body".localizedFormat(release.version, release.build))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if !release.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("update.whatsNew".localized)
                            .font(.headline)
                        Text(release.notes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .surface(cornerRadius: 20)
                }

                VStack(spacing: 10) {
                    ForEach(installers) { installer in
                        if installer == installers.first {
                            installButton(installer)
                                .prominentButton()
                        } else {
                            installButton(installer)
                                .secondaryButton()
                        }
                    }
                    if let page = updates.siteURL ?? release.releaseURL {
                        Button {
                            openURL(page)
                        } label: {
                            Text("update.page".localized)
                                .frame(maxWidth: .infinity)
                        }
                        .secondaryButton()
                    }
                    Button("update.later".localized) {
                        updates.skip(release)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(ThemedBackground())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func installButton(_ installer: Installer) -> some View {
        Button {
            if let url = updates.link(for: installer, release: release) {
                openURL(url)
            }
        } label: {
            Text(installer == .direct ? "update.direct".localized : "update.with".localizedFormat(installer.name))
                .frame(maxWidth: .infinity)
        }
    }
}
