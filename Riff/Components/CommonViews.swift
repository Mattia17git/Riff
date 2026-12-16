import SwiftUI

struct PickShape: Shape {
    func path(in rect: CGRect) -> Path {
        let scaleX = rect.width / 88
        let scaleY = rect.height / 88

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (x - 6) * scaleX, y: rect.minY + (y - 6) * scaleY)
        }

        var path = Path()
        path.move(to: point(50, 6))
        path.addCurve(to: point(94, 36), control1: point(80, 6), control2: point(94, 18))
        path.addCurve(to: point(56, 92), control1: point(94, 56), control2: point(70, 82))
        path.addQuadCurve(to: point(44, 92), control: point(50, 96))
        path.addCurve(to: point(6, 36), control1: point(30, 82), control2: point(6, 56))
        path.addCurve(to: point(50, 6), control1: point(6, 18), control2: point(20, 6))
        path.closeSubpath()
        return path
    }
}

struct RiffLogo: View {
    var size: CGFloat = 96
    var animated = false

    @Environment(AppSettings.self) private var settings
    @State private var pulse = false

    private let heights: [CGFloat] = [0.17, 0.31, 0.46, 0.31, 0.17]

    var body: some View {
        ZStack {
            PickShape()
                .fill(settings.accent.color.opacity(0.55))
                .blur(radius: size * 0.22)
                .offset(y: size * 0.06)
            PickShape()
                .fill(settings.accent.gradient)
            HStack(spacing: size * 0.052) {
                ForEach(heights.indices, id: \.self) { index in
                    Capsule()
                        .fill(Color.inverse)
                        .frame(width: size * 0.072, height: size * heights[index] * (pulse && animated ? (index % 2 == 0 ? 1.18 : 0.8) : 1))
                }
            }
            .offset(y: -size * 0.06)
        }
        .frame(width: size, height: size)
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

struct ArtworkView: View {
    let url: URL?
    var cornerRadius: CGFloat = 16

    @Environment(AppSettings.self) private var settings

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(settings.accent.gradient)
                .opacity(0.35)
            Image(systemName: "music.note")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.primary.opacity(0.5))
            if let url {
                AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.25))) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .scaledToFill()
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.weight(.bold))
                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct Chip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? Color.inverse : Color.primary)
                .background {
                    Capsule().fill(isSelected ? AnyShapeStyle(settings.accent.gradient) : AnyShapeStyle(Color.primary.opacity(0.07)))
                }
        }
        .buttonStyle(PressableStyle())
    }
}

struct InfoTile: View {
    let title: String
    let value: String
    let systemImage: String
    var action: (() -> Void)? = nil

    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button {
            action?()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(settings.accent.color)
                Text(value)
                    .font(.headline.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color.primary)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .surface(cornerRadius: 20, interactive: action != nil)
        }
        .buttonStyle(PressableStyle())
        .disabled(action == nil)
    }
}

struct StatusCard: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(settings.accent.gradient)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .secondaryButton()
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .surface()
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

struct StrumPatternView: View {
    let pattern: StrumPattern

    @Environment(AppSettings.self) private var settings

    private let counts = ["1", "&", "2", "&", "3", "&", "4", "&"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(pattern.strokes.indices, id: \.self) { index in
                VStack(spacing: 8) {
                    symbol(for: pattern.strokes[index])
                        .frame(height: 30)
                    Text(counts[index % counts.count])
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(index % 2 == 0 ? Color.primary : Color.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func symbol(for stroke: StrumPattern.Stroke) -> some View {
        switch stroke {
        case .down:
            Image(systemName: "arrow.down")
                .font(.title2.weight(.heavy))
                .foregroundStyle(settings.accent.color)
        case .up:
            Image(systemName: "arrow.up")
                .font(.title2.weight(.heavy))
                .foregroundStyle(settings.accent.companion)
        case .rest:
            Circle()
                .fill(Color.secondary.opacity(0.35))
                .frame(width: 6, height: 6)
        }
    }
}
