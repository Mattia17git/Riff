import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case liquidGlass
    case aurora
    case midnight
    case daylight

    var id: String { rawValue }

    var title: String { "theme.\(rawValue)".localized }

    var subtitle: String { "theme.\(rawValue).subtitle".localized }

    var colorScheme: ColorScheme? {
        switch self {
        case .liquidGlass: return nil
        case .aurora, .midnight: return .dark
        case .daylight: return .light
        }
    }

    var isSupported: Bool {
        self != .liquidGlass || SystemInfo.supportsLiquidGlass
    }

    static var preferredDefault: AppTheme {
        SystemInfo.supportsLiquidGlass ? .liquidGlass : .aurora
    }

    static var fallback: AppTheme { .aurora }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    case ember
    case ocean
    case lime
    case violet
    case rose
    case gold

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .ember: return Color(red: 1.0, green: 0.42, blue: 0.24)
        case .ocean: return Color(red: 0.18, green: 0.58, blue: 1.0)
        case .lime: return Color(red: 0.22, green: 0.82, blue: 0.48)
        case .violet: return Color(red: 0.56, green: 0.38, blue: 0.98)
        case .rose: return Color(red: 1.0, green: 0.3, blue: 0.55)
        case .gold: return Color(red: 0.96, green: 0.7, blue: 0.2)
        }
    }

    var companion: Color {
        switch self {
        case .ember: return Color(red: 1.0, green: 0.2, blue: 0.45)
        case .ocean: return Color(red: 0.36, green: 0.3, blue: 0.95)
        case .lime: return Color(red: 0.1, green: 0.6, blue: 0.75)
        case .violet: return Color(red: 0.95, green: 0.35, blue: 0.7)
        case .rose: return Color(red: 1.0, green: 0.55, blue: 0.3)
        case .gold: return Color(red: 1.0, green: 0.42, blue: 0.24)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [color, companion], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct ThemedBackground: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            switch settings.theme {
            case .liquidGlass:
                Color(.systemGroupedBackground)
                glow(opacity: colorScheme == .dark ? 0.35 : 0.22)
            case .aurora:
                LinearGradient(
                    colors: [Color(red: 0.08, green: 0.06, blue: 0.16), Color(red: 0.02, green: 0.02, blue: 0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                glow(opacity: 0.45)
            case .midnight:
                Color(red: 0.03, green: 0.03, blue: 0.045)
            case .daylight:
                Color(red: 0.965, green: 0.958, blue: 0.948)
            }
        }
        .ignoresSafeArea()
    }

    private func glow(opacity: Double) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                Circle()
                    .fill(settings.accent.color)
                    .frame(width: width * 0.9)
                    .blur(radius: 90)
                    .offset(x: -width * 0.35, y: -proxy.size.height * 0.3)
                Circle()
                    .fill(settings.accent.companion)
                    .frame(width: width * 0.8)
                    .blur(radius: 100)
                    .offset(x: width * 0.4, y: proxy.size.height * 0.05)
                Circle()
                    .fill(Color(red: 0.3, green: 0.4, blue: 1.0))
                    .frame(width: width * 0.7)
                    .blur(radius: 110)
                    .offset(x: -width * 0.2, y: proxy.size.height * 0.4)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .opacity(opacity)
        }
        .allowsHitTesting(false)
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
                content.background(.ultraThinMaterial, in: shape)
            }
        case .aurora:
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
        case .midnight:
            content
                .background(Color.white.opacity(0.055), in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
        case .daylight:
            content
                .background(Color.white, in: shape)
                .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
        }
    }
}

struct ProminentButtonModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings

    @ViewBuilder
    func body(content: Content) -> some View {
        if settings.theme == .liquidGlass {
            if #available(iOS 26.0, *) {
                content.buttonStyle(.glassProminent)
            } else {
                content.buttonStyle(FilledButtonStyle(gradient: settings.accent.gradient))
            }
        } else {
            content.buttonStyle(FilledButtonStyle(gradient: settings.accent.gradient))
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
                content.buttonStyle(SoftButtonStyle(tint: settings.accent.color))
            }
        } else {
            content.buttonStyle(SoftButtonStyle(tint: settings.accent.color))
        }
    }
}

struct FilledButtonStyle: ButtonStyle {
    let gradient: LinearGradient

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(gradient, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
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
            .background(tint.opacity(configuration.isPressed ? 0.24 : 0.14), in: Capsule())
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
        case .aurora:
            content.listRowBackground(Rectangle().fill(.ultraThinMaterial))
        case .midnight:
            content.listRowBackground(Color.white.opacity(0.055))
        case .daylight:
            content.listRowBackground(Color.white)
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
