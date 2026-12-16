import SwiftUI
import UIKit

extension Color {
    static let inverse = Color(uiColor: .systemBackground)
}

enum AppTheme: String, CaseIterable, Identifiable {
    case midnight
    case daylight
    case liquidGlass

    var id: String { rawValue }

    var title: String { "theme.\(rawValue)".localized }

    var subtitle: String { "theme.\(rawValue).subtitle".localized }

    var colorScheme: ColorScheme? {
        switch self {
        case .liquidGlass: return nil
        case .midnight: return .dark
        case .daylight: return .light
        }
    }

    var isSupported: Bool {
        self != .liquidGlass || SystemInfo.supportsLiquidGlass
    }

    static var preferredDefault: AppTheme { .midnight }

    static var fallback: AppTheme { .midnight }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    case mono

    var id: String { rawValue }

    var color: Color { Color.primary }

    var companion: Color { Color.primary.opacity(0.55) }

    var gradient: LinearGradient {
        LinearGradient(colors: [Color.primary, Color.primary], startPoint: .top, endPoint: .bottom)
    }
}

struct ThemedBackground: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            switch settings.theme {
            case .liquidGlass:
                Color(uiColor: .systemBackground)
            case .midnight:
                Color.black
            case .daylight:
                Color.white
            }
        }
        .ignoresSafeArea()
    }
}

struct SurfaceModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings
    let cornerRadius: CGFloat
    let interactive: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        switch settings.theme {
        case .liquidGlass:
            if #available(iOS 26.0, *) {
                if interactive {
                    content.glassEffect(Glass.regular.interactive(), in: shape)
                } else {
                    content.glassEffect(Glass.regular, in: shape)
                }
            } else {
                content.background(Color(uiColor: .secondarySystemBackground), in: shape)
            }
        case .midnight:
            content
                .background(Color(white: 0.08), in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
        case .daylight:
            content
                .background(Color(white: 0.96), in: shape)
                .overlay(shape.strokeBorder(Color.black.opacity(0.07), lineWidth: 1))
        }
    }
}

struct ProminentButtonModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings

    @ViewBuilder
    func body(content: Content) -> some View {
        if settings.theme == .liquidGlass {
            if #available(iOS 26.0, *) {
                content.buttonStyle(.glass)
            } else {
                content.buttonStyle(FilledButtonStyle())
            }
        } else {
            content.buttonStyle(FilledButtonStyle())
        }
    }
}

struct SecondaryButtonModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings

    @ViewBuilder
    func body(content: Content) -> some View {
        if settings.theme == .liquidGlass {
            if #available(iOS 26.0, *) {
                content.buttonStyle(.glass)
            } else {
                content.buttonStyle(SoftButtonStyle(tint: Color.primary))
            }
        } else {
            content.buttonStyle(SoftButtonStyle(tint: Color.primary))
        }
    }
}

struct FilledButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.inverse)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color.primary, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Color(uiColor: configuration.isPressed ? .tertiarySystemBackground : .secondarySystemBackground), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct ThemedListRowModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings

    @ViewBuilder
    func body(content: Content) -> some View {
        switch settings.theme {
        case .liquidGlass:
            content
        case .midnight:
            content.listRowBackground(Color(white: 0.08))
        case .daylight:
            content.listRowBackground(Color(white: 0.96))
        }
    }
}

extension View {
    func surface(cornerRadius: CGFloat = 24, interactive: Bool = false) -> some View {
        modifier(SurfaceModifier(cornerRadius: cornerRadius, interactive: interactive))
    }

    func prominentButton() -> some View {
        modifier(ProminentButtonModifier())
    }

    func secondaryButton() -> some View {
        modifier(SecondaryButtonModifier())
    }

    func themedRow() -> some View {
        modifier(ThemedListRowModifier())
    }
}
