import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(SpotifyService.self) private var spotify
    @Environment(LibraryStore.self) private var library
    @Environment(UpdateService.self) private var updates

    @State private var confirmClear = false

    var body: some View {
        @Bindable var settings = settings
        @Bindable var updates = updates
        NavigationStack {
            Form {
                Section("settings.appearance".localized) {
                    NavigationLink {
                        ThemeSettingsView()
                    } label: {
                        LabeledContent("settings.theme".localized, value: settings.theme.title)
                    }
                }
                .themedRow()

                Section("settings.language".localized) {
                    Picker("settings.language".localized, selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text("\(language.flag)  \(language.nativeName)").tag(language)
                        }
                    }
                }
                .themedRow()

                Section {
                    Picker("settings.noteNames".localized, selection: $settings.noteNaming) {
                        ForEach(NoteNaming.allCases) { naming in
                            Text(naming.sample).tag(naming)
                        }
                    }
                    Picker("settings.accidentals".localized, selection: $settings.accidentals) {
                        ForEach(AccidentalPreference.allCases) { preference in
                            Text(preference.title).tag(preference)
                        }
                    }
                    Toggle("settings.leftHanded".localized, isOn: $settings.leftHanded)
                    Stepper(value: $settings.referencePitch, in: 425...455, step: 1) {
                        LabeledContent("settings.reference".localized, value: "\(Int(settings.referencePitch)) Hz")
                    }
                    Picker("settings.defaultTuning".localized, selection: $settings.tunerTuningID) {
                        ForEach(Tuning.all) { tuning in
                            Text(tuning.name).tag(tuning.id)
                        }
                    }
                } header: {
                    Text("settings.music".localized)
                } footer: {
                    Text("settings.leftHanded.footer".localized)
                }
                .themedRow()

                Section("Spotify") {
                    if spotify.isConnected {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(SpotifyBrand.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("spotify.connected".localized)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(spotify.profile?.name ?? "Spotify")
                                    .font(.headline)
                            }
                        }
                        Button("spotify.disconnect".localized, role: .destructive) {
                            spotify.disconnect()
                        }
                    } else {
                        SpotifyConnectButton()
                            .padding(.vertical, 4)
                    }
                    NavigationLink {
                        ScrollView {
                            SpotifyDeveloperCard()
                                .padding(20)
                        }
                        .background(ThemedBackground())
                        .navigationTitle("spotify.developer.title".localized)
                        .navigationBarTitleDisplayMode(.inline)
                    } label: {
                        Label("spotify.developer.title".localized, systemImage: "key.fill")
                    }
                }
                .themedRow()

                if updates.isAvailable {
                    Section("settings.updates".localized) {
                        Toggle("update.auto".localized, isOn: $updates.autoCheck)
                        Button {
                            Task { await updates.check(userInitiated: true) }
                        } label: {
                            HStack {
                                Text("update.check".localized)
                                    .foregroundStyle(Color.primary)
                                Spacer()
                                updateStatus
                            }
                        }
                        .disabled(updates.status == .checking)
                    }
                    .themedRow()
                }

                Section("settings.general".localized) {
                    Toggle("settings.haptics".localized, isOn: $settings.hapticsEnabled)
                    Button("settings.showWelcome".localized) {
                        settings.restartOnboarding()
                    }
                    Button("settings.clearHistory".localized, role: .destructive) {
                        confirmClear = true
                    }
                }
                .themedRow()

                Section {
                    LabeledContent("settings.version".localized, value: SystemInfo.appVersion)
                    LabeledContent("iOS", value: SystemInfo.iOSVersion)
                    if let repository = SystemInfo.repositoryURL {
                        Link(destination: repository) {
                            Label("settings.source".localized, systemImage: "chevron.left.forwardslash.chevron.right")
                        }
                    }
                } header: {
                    Text("settings.about".localized)
                } footer: {
                    Text("settings.credits".localized)
                        .padding(.top, 8)
                }
                .themedRow()
            }
            .scrollContentBackground(.hidden)
            .background(ThemedBackground())
            .navigationTitle("tab.settings".localized)
            .confirmationDialog("settings.clearHistory.confirm".localized, isPresented: $confirmClear, titleVisibility: .visible) {
                Button("settings.clearHistory".localized, role: .destructive) {
                    library.clearHistory()
                }
            }
        }
    }

    @ViewBuilder
    private var updateStatus: some View {
        switch updates.status {
        case .idle:
            EmptyView()
        case .checking:
            ProgressView()
        case .upToDate:
            Text("update.upToDate".localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .available:
            Text("update.availableShort".localizedFormat(updates.latest?.version ?? ""))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.primary)
        case .failed:
            Text("update.failed".localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct ThemeSettingsView: View {
    var body: some View {
        ZStack {
            ThemedBackground()
            ScrollView {
                VStack(spacing: 18) {
                    DeviceCard()
                    ThemeGrid()
                }
                .padding(20)
            }
        }
        .navigationTitle("settings.theme".localized)
        .navigationBarTitleDisplayMode(.inline)
    }
}
