import SwiftUI
import UIKit
import Observation

enum AppTab: Hashable {
    case discover
    case tuner
    case chords
    case metronome
    case settings
}

@MainActor
@Observable
final class AppSettings {
    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.onboarding) }
    }

    var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Keys.language)
            Localizer.shared.apply(language)
        }
    }

    var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }

    var accent: AccentChoice {
        didSet { defaults.set(accent.rawValue, forKey: Keys.accent) }
    }

    var noteNaming: NoteNaming {
        didSet {
            defaults.set(noteNaming.rawValue, forKey: Keys.naming)
            Notation.naming = noteNaming
        }
    }

    var accidentals: AccidentalPreference {
        didSet {
            defaults.set(accidentals.rawValue, forKey: Keys.accidentals)
            Notation.accidentals = accidentals
        }
    }

    var leftHanded: Bool {
        didSet { defaults.set(leftHanded, forKey: Keys.leftHanded) }
    }

    var referencePitch: Double {
        didSet { defaults.set(referencePitch, forKey: Keys.reference) }
    }

    var hapticsEnabled: Bool {
        didSet {
            defaults.set(hapticsEnabled, forKey: Keys.haptics)
            Haptics.isEnabled = hapticsEnabled
        }
    }

    var tunerTuningID: String {
        didSet { defaults.set(tunerTuningID, forKey: Keys.tuning) }
    }

    var metronomeTempo: Double {
        didSet { defaults.set(metronomeTempo, forKey: Keys.tempo) }
    }

    var selectedTab: AppTab = .discover
    var onboardingStep = 0

    private let defaults = UserDefaults.standard

    var renderKey: String {
        "\(language.rawValue)-\(noteNaming.rawValue)-\(accidentals.rawValue)"
    }

    var tunerTuning: Tuning { Tuning.with(id: tunerTuningID) }

    init() {
        let store = UserDefaults.standard
        hasCompletedOnboarding = store.bool(forKey: Keys.onboarding)
        language = AppLanguage(rawValue: store.string(forKey: Keys.language) ?? "") ?? .english
        let storedTheme = AppTheme(rawValue: store.string(forKey: Keys.theme) ?? "") ?? AppTheme.preferredDefault
        theme = storedTheme.isSupported ? storedTheme : AppTheme.fallback
        accent = AccentChoice(rawValue: store.string(forKey: Keys.accent) ?? "") ?? .ember
        noteNaming = NoteNaming(rawValue: store.string(forKey: Keys.naming) ?? "") ?? .english
        accidentals = AccidentalPreference(rawValue: store.string(forKey: Keys.accidentals) ?? "") ?? .auto
        leftHanded = store.bool(forKey: Keys.leftHanded)
        let reference = store.double(forKey: Keys.reference)
        referencePitch = reference == 0 ? 440 : reference
        hapticsEnabled = store.object(forKey: Keys.haptics) as? Bool ?? true
        tunerTuningID = store.string(forKey: Keys.tuning) ?? Tuning.standard.id
        let tempo = store.double(forKey: Keys.tempo)
        metronomeTempo = tempo == 0 ? 100 : tempo

        Localizer.shared.apply(language)
        Notation.naming = noteNaming
        Notation.accidentals = accidentals
        Haptics.isEnabled = hapticsEnabled
    }

    func restartOnboarding() {
        onboardingStep = 0
        hasCompletedOnboarding = false
    }

    private enum Keys {
        static let onboarding = "settings.onboarding"
        static let language = "settings.language"
        static let theme = "settings.theme"
        static let accent = "settings.accent"
        static let naming = "settings.naming"
        static let accidentals = "settings.accidentals"
        static let leftHanded = "settings.leftHanded"
        static let reference = "settings.reference"
        static let haptics = "settings.haptics"
        static let tuning = "settings.tuning"
        static let tempo = "settings.tempo"
    }
}

enum SystemInfo {
    static var supportsLiquidGlass: Bool {
        if #available(iOS 26.0, *) {
            return true
        }
        return false
    }

    static var iOSVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        if version.patchVersion > 0 {
            return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        }
        return "\(version.majorVersion).\(version.minorVersion)"
    }

    static var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(short) (\(build))"
    }

    static var repositoryURL: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "RiffRepository") as? String,
              !value.trimmingCharacters(in: .whitespaces).isEmpty,
              !value.hasPrefix("$")
        else { return nil }
        return URL(string: "https://github.com/\(value)")
    }
}

@MainActor
enum Haptics {
    static var isEnabled = true

    static func tap() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func selection() {
        guard isEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func beat(accent: Bool) {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: accent ? .heavy : .soft).impactOccurred()
    }
}
