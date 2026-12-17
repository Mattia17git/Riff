import SwiftUI

@main
struct RiffApp: App {
    @State private var settings = AppSettings()
    @State private var spotify = SpotifyService()
    @State private var library = LibraryStore()
    @State private var updates = UpdateService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(spotify)
                .environment(library)
                .environment(updates)
        }
    }
}

struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        ZStack {
            if settings.hasCompletedOnboarding {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .id(settings.renderKey)
        .tint(settings.accent.color)
        .preferredColorScheme(settings.theme.colorScheme)
        .environment(\.locale, settings.language.locale)
        .environment(\.layoutDirection, settings.language.isRightToLeft ? .rightToLeft : .leftToRight)
        .animation(.smooth(duration: 0.45), value: settings.hasCompletedOnboarding)
    }
}

struct MainTabView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(UpdateService.self) private var updates

    var body: some View {
        @Bindable var settings = settings
        @Bindable var updates = updates
        TabView(selection: $settings.selectedTab) {
            DiscoverView()
                .tabItem { Label("tab.discover".localized, systemImage: "music.note.list") }
                .tag(AppTab.discover)
            TunerView()
                .tabItem { Label("tab.tuner".localized, systemImage: "tuningfork") }
                .tag(AppTab.tuner)
            ChordsView()
                .tabItem { Label("tab.chords".localized, systemImage: "square.grid.3x3.fill") }
                .tag(AppTab.chords)
            MetronomeView()
                .tabItem { Label("tab.metronome".localized, systemImage: "metronome") }
                .tag(AppTab.metronome)
            SettingsView()
                .tabItem { Label("tab.settings".localized, systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
        .modifier(TabBarBehavior())
        .sheet(item: $updates.presented) { release in
            UpdateSheet(release: release)
        }
        .task {
            await updates.checkOnLaunch()
        }
    }
}

private struct TabBarBehavior: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}
