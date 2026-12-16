import SwiftUI

struct OnboardingView: View {
    @Environment(AppSettings.self) private var settings

    private let lastStep = 3

    var body: some View {
        @Bindable var settings = settings
        ZStack {
            ThemedBackground()
            VStack(spacing: 0) {
                topBar
                TabView(selection: $settings.onboardingStep) {
                    WelcomeStep().tag(0)
                    AppearanceStep().tag(1)
                    PreferencesStep().tag(2)
                    SpotifyStep().tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                footer
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                Haptics.tap()
                withAnimation(.smooth) { settings.onboardingStep = max(0, settings.onboardingStep - 1) }
            } label: {
                Image(systemName: "chevron.backward")
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                    .frame(width: 42, height: 42)
                    .surface(cornerRadius: 21, interactive: true)
            }
            .buttonStyle(PressableStyle())
            .opacity(settings.onboardingStep > 0 ? 1 : 0)
            .disabled(settings.onboardingStep == 0)

            Spacer()

            HStack(spacing: 6) {
                ForEach(0...lastStep, id: \.self) { index in
                    Capsule()
                        .fill(index == settings.onboardingStep ? AnyShapeStyle(settings.accent.gradient) : AnyShapeStyle(Color.primary.opacity(0.15)))
                        .frame(width: index == settings.onboardingStep ? 26 : 8, height: 8)
                }
            }
            .animation(.smooth, value: settings.onboardingStep)

            Spacer()

            Color.clear.frame(width: 42, height: 42)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var footer: some View {
        Button {
            Haptics.tap()
            if settings.onboardingStep < lastStep {
                withAnimation(.smooth) { settings.onboardingStep += 1 }
            } else {
                Haptics.success()
                settings.hasCompletedOnboarding = true
            }
        } label: {
            Text(settings.onboardingStep < lastStep ? "onboarding.continue".localized : "onboarding.start".localized)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .prominentButton()
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .padding(.top, 8)
    }
}

private struct StepHeader: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WelcomeStep: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                RiffLogo(size: 116, animated: true)
                    .padding(.top, 24)
                VStack(spacing: 8) {
                    Text("Riff")
                        .font(.system(size: 54, weight: .heavy, design: .rounded))
                    Text("onboarding.welcome.tagline".localized)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                VStack(alignment: .leading, spacing: 18) {
                    FeatureRow(systemImage: "music.note.list", title: "onboarding.feature.songs.title".localized, message: "onboarding.feature.songs.body".localized)
                    FeatureRow(systemImage: "tuningfork", title: "onboarding.feature.tuner.title".localized, message: "onboarding.feature.tuner.body".localized)
                    FeatureRow(systemImage: "guitars.fill", title: "onboarding.feature.chords.title".localized, message: "onboarding.feature.chords.body".localized)
                }
                .padding(20)
                .surface()
                VStack(spacing: 10) {
                    Text("onboarding.language".localized)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    LanguageMenu()
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }
}

private struct FeatureRow: View {
    let systemImage: String
    let title: String
    let message: String

    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(settings.accent.gradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

struct LanguageMenu: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Menu {
            ForEach(AppLanguage.allCases) { language in
                Button {
                    settings.language = language
                } label: {
                    if language == settings.language {
                        Label("\(language.flag)  \(language.nativeName)", systemImage: "checkmark")
                    } else {
                        Text("\(language.flag)  \(language.nativeName)")
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text(settings.language.flag)
                Text(settings.language.nativeName)
                    .font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .surface(cornerRadius: 22, interactive: true)
        }
    }
}

private struct AppearanceStep: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                StepHeader(title: "onboarding.appearance.title".localized, message: "onboarding.appearance.body".localized)
                    .padding(.top, 20)
                DeviceCard()
                ThemeGrid()
                VStack(alignment: .leading, spacing: 12) {
                    Text("settings.accent".localized)
                        .font(.headline)
                    AccentPicker()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .surface()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }
}

struct DeviceCard: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "iphone")
                .font(.title2.weight(.semibold))
                .foregroundStyle(settings.accent.color)
                .frame(width: 44, height: 44)
                .background(settings.accent.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text("iOS \(SystemInfo.iOSVersion)")
                    .font(.headline)
                Text(SystemInfo.supportsLiquidGlass ? "onboarding.appearance.glassReady".localized : "onboarding.appearance.glassUnavailable".localized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: SystemInfo.supportsLiquidGlass ? "checkmark.seal.fill" : "info.circle.fill")
                .foregroundStyle(SystemInfo.supportsLiquidGlass ? Color.green : Color.secondary)
        }
        .padding(16)
        .surface()
    }
}

struct ThemeGrid: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(AppTheme.allCases) { theme in
                ThemeCard(theme: theme)
            }
        }
    }
}

private struct ThemeCard: View {
    let theme: AppTheme

    @Environment(AppSettings.self) private var settings

    private var isSelected: Bool { settings.theme == theme }

    var body: some View {
        Button {
            guard theme.isSupported else { return }
            Haptics.selection()
            withAnimation(.smooth) { settings.theme = theme }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ThemePreview(theme: theme)
                    .frame(height: 96)
                HStack(spacing: 6) {
                    Text(theme.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(settings.accent.color)
                    } else if !theme.isSupported {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(theme.isSupported ? theme.subtitle : "theme.requires26".localized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(10)
            .surface(cornerRadius: 22)
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(isSelected ? settings.accent.color : Color.clear, lineWidth: 2)
            }
            .opacity(theme.isSupported ? 1 : 0.55)
        }
        .buttonStyle(PressableStyle())
        .foregroundStyle(Color.primary)
    }
}

private struct ThemePreview: View {
    let theme: AppTheme

    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            background
            VStack(spacing: 6) {
                miniCard
                HStack(spacing: 6) {
                    miniCard
                    miniCard
                }
            }
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .environment(\.colorScheme, theme.colorScheme ?? colorScheme)
    }

    @ViewBuilder
    private var background: some View {
        switch theme {
        case .liquidGlass:
            LinearGradient(colors: [settings.accent.color, settings.accent.companion, Color(red: 0.3, green: 0.45, blue: 1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .aurora:
            ZStack {
                Color(red: 0.06, green: 0.05, blue: 0.13)
                Circle()
                    .fill(settings.accent.color)
                    .frame(width: 90)
                    .blur(radius: 30)
                    .offset(x: -40, y: -20)
                Circle()
                    .fill(Color(red: 0.3, green: 0.4, blue: 1))
                    .frame(width: 80)
                    .blur(radius: 30)
                    .offset(x: 50, y: 30)
            }
        case .midnight:
            Color(red: 0.03, green: 0.03, blue: 0.045)
        case .daylight:
            Color(red: 0.965, green: 0.958, blue: 0.948)
        }
    }

    @ViewBuilder
    private var miniCard: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        let content = HStack(spacing: 5) {
            Circle()
                .fill(settings.accent.color)
                .frame(width: 9, height: 9)
            Capsule()
                .fill(Color.primary.opacity(0.35))
                .frame(height: 5)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)

        switch theme {
        case .liquidGlass:
            if #available(iOS 26.0, *) {
                content.glassEffect(Glass.regular, in: shape)
            } else {
                content
                    .background(.ultraThinMaterial, in: shape)
                    .overlay(shape.strokeBorder(Color.white.opacity(0.5), lineWidth: 0.8))
            }
        case .aurora:
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.1), lineWidth: 0.8))
        case .midnight:
            content.background(Color.white.opacity(0.08), in: shape)
        case .daylight:
            content
                .background(Color.white, in: shape)
                .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
        }
    }
}

struct AccentPicker: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AccentChoice.allCases) { choice in
                Button {
                    Haptics.selection()
                    withAnimation(.smooth) { settings.accent = choice }
                } label: {
                    Circle()
                        .fill(choice.gradient)
                        .frame(width: 32, height: 32)
                        .padding(4)
                        .overlay {
                            Circle()
                                .strokeBorder(settings.accent == choice ? Color.primary : Color.clear, lineWidth: 2.5)
                        }
                }
                .buttonStyle(PressableStyle())
                .frame(maxWidth: .infinity)
                .accessibilityLabel(choice.rawValue)
            }
        }
    }
}

private struct PreferencesStep: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                StepHeader(title: "onboarding.preferences.title".localized, message: "onboarding.preferences.body".localized)
                    .padding(.top, 20)
                PreferencesCard()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }
}

struct PreferencesCard: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 18) {
            PreferenceRow(systemImage: "textformat", title: "settings.noteNames".localized) {
                Picker("settings.noteNames".localized, selection: $settings.noteNaming) {
                    ForEach(NoteNaming.allCases) { naming in
                        Text(naming.sample).tag(naming)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
            }
            Divider()
            PreferenceRow(systemImage: "hand.raised.fill", title: "settings.leftHanded".localized, subtitle: "settings.leftHanded.footer".localized) {
                Toggle("", isOn: $settings.leftHanded)
                    .labelsHidden()
            }
            Divider()
            PreferenceRow(systemImage: "waveform.path", title: "settings.reference".localized, subtitle: "settings.reference.footer".localized) {
                Stepper(value: $settings.referencePitch, in: 425...455, step: 1) {
                    Text("\(Int(settings.referencePitch)) Hz")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                }
                .fixedSize()
            }
            Divider()
            PreferenceRow(systemImage: "iphone.radiowaves.left.and.right", title: "settings.haptics".localized) {
                Toggle("", isOn: $settings.hapticsEnabled)
                    .labelsHidden()
            }
        }
        .padding(18)
        .surface()
    }
}

struct PreferenceRow<Control: View>: View {
    let systemImage: String
    let title: String
    var subtitle: String? = nil
    @ViewBuilder let control: Control

    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(settings.accent.color)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            control
        }
    }
}

private struct SpotifyStep: View {
    @Environment(SpotifyService.self) private var spotify
    @State private var showDeveloper = false

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(SpotifyBrand.green.opacity(0.2))
                        .frame(width: 112, height: 112)
                    Image(systemName: "music.note.house.fill")
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundStyle(SpotifyBrand.green)
                }
                .padding(.top, 24)
                StepHeader(title: "onboarding.spotify.title".localized, message: "onboarding.spotify.body".localized)

                if spotify.isConnected {
                    SpotifyAccountBadge()
                } else {
                    SpotifyConnectButton()
                }

                Text("onboarding.spotify.optional".localized)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if !spotify.isConnected {
                    DisclosureGroup(isExpanded: $showDeveloper) {
                        SpotifyDeveloperCard()
                            .padding(.top, 12)
                    } label: {
                        Text("spotify.developer.title".localized)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.primary)
                    }
                    .tint(Color.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            showDeveloper = !spotify.hasClientID
        }
    }
}
