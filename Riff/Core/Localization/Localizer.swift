import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case italian = "it"
    case spanish = "es"
    case french = "fr"
    case german = "de"
    case portuguese = "pt"
    case russian = "ru"
    case chinese = "zh-Hans"
    case japanese = "ja"
    case korean = "ko"
    case hindi = "hi"
    case arabic = "ar"

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .english: return "English"
        case .italian: return "Italiano"
        case .spanish: return "Español"
        case .french: return "Français"
        case .german: return "Deutsch"
        case .portuguese: return "Português"
        case .russian: return "Русский"
        case .chinese: return "简体中文"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .hindi: return "हिन्दी"
        case .arabic: return "العربية"
        }
    }

    var flag: String {
        switch self {
        case .english: return "🇬🇧"
        case .italian: return "🇮🇹"
        case .spanish: return "🇪🇸"
        case .french: return "🇫🇷"
        case .german: return "🇩🇪"
        case .portuguese: return "🇧🇷"
        case .russian: return "🇷🇺"
        case .chinese: return "🇨🇳"
        case .japanese: return "🇯🇵"
        case .korean: return "🇰🇷"
        case .hindi: return "🇮🇳"
        case .arabic: return "🇸🇦"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }

    var isRightToLeft: Bool { self == .arabic }
}

final class Localizer {
    static let shared = Localizer()

    private let missing = "\u{1F}"
    private var bundle: Bundle
    private let fallback: Bundle
    private(set) var locale = Locale(identifier: "en")

    private init() {
        let english = Localizer.bundle(for: "en") ?? .main
        fallback = english
        bundle = english
    }

    func apply(_ language: AppLanguage) {
        bundle = Localizer.bundle(for: language.rawValue) ?? fallback
        locale = language.locale
    }

    func string(_ key: String) -> String {
        let value = bundle.localizedString(forKey: key, value: missing, table: nil)
        if value != missing { return value }
        let english = fallback.localizedString(forKey: key, value: missing, table: nil)
        return english == missing ? key : english
    }

    private static func bundle(for code: String) -> Bundle? {
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj") else { return nil }
        return Bundle(path: path)
    }
}

extension String {
    var localized: String { Localizer.shared.string(self) }

    func localizedFormat(_ arguments: CVarArg...) -> String {
        String(format: Localizer.shared.string(self), locale: Localizer.shared.locale, arguments: arguments)
    }
}
