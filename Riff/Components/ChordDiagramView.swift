import SwiftUI

struct ChordDiagramView: View {
    let voicing: ChordVoicing
    var showFingers = true

    @Environment(AppSettings.self) private var settings

    var body: some View {
        Canvas { context, size in
            draw(in: context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel(voicing.frets.map { $0 < 0 ? "x" : String($0) }.joined(separator: " "))
    }

    private func draw(in context: GraphicsContext, size: CGSize) {
        let accent = settings.accent.color
        let ink = Color.primary
        let fretCount = 5
        let base = voicing.baseFret
        let left = size.width * (base > 1 ? 0.17 : 0.09)
        let right = size.width * 0.09
        let top = size.height * 0.15
        let bottom = size.height * 0.04
        let width = size.width - left - right
        let height = size.height - top - bottom
        let stringGap = width / 5
        let fretGap = height / CGFloat(fretCount)
        let radius = min(stringGap, fretGap) * 0.38
        let leftHanded = settings.leftHanded

        func x(_ string: Int) -> CGFloat {
            left + CGFloat(leftHanded ? 5 - string : string) * stringGap
        }

        func y(row: Int) -> CGFloat {
            top + (CGFloat(row) + 0.5) * fretGap
        }

        for fret in 0...fretCount {
            var line = Path()
            let position = top + CGFloat(fret) * fretGap
            line.move(to: CGPoint(x: left, y: position))
            line.addLine(to: CGPoint(x: left + width, y: position))
            context.stroke(line, with: .color(ink.opacity(0.28)), lineWidth: 1)
        }

        if base == 1 {
            let nut = CGRect(x: left - 1, y: top - 3, width: width + 2, height: 4.5)
            context.fill(Path(roundedRect: nut, cornerRadius: 2), with: .color(ink.opacity(0.85)))
        } else {
            let label = Text("\(base)fr")
                .font(.system(size: max(9, radius * 0.95), weight: .semibold, design: .rounded))
                .foregroundStyle(ink.opacity(0.55))
            context.draw(label, at: CGPoint(x: left * 0.45, y: y(row: 0)))
        }

        for string in 0..<6 {
            var line = Path()
            line.move(to: CGPoint(x: x(string), y: top))
            line.addLine(to: CGPoint(x: x(string), y: top + height))
            context.stroke(line, with: .color(ink.opacity(0.5)), lineWidth: 0.8 + CGFloat(5 - string) * 0.22)
        }

        let markerY = top - max(radius * 1.25, 9)
        let markerSize = max(radius * 1.1, 7)
        for string in 0..<6 {
            let fret = voicing.frets[string]
            if fret < 0 {
                let cross = Text("×")
                    .font(.system(size: markerSize * 1.25, weight: .semibold, design: .rounded))
                    .foregroundStyle(ink.opacity(0.5))
                context.draw(cross, at: CGPoint(x: x(string), y: markerY))
            } else if fret == 0 {
                let ring = CGRect(x: x(string) - markerSize / 2, y: markerY - markerSize / 2, width: markerSize, height: markerSize)
                context.stroke(Path(ellipseIn: ring), with: .color(ink.opacity(0.6)), lineWidth: 1.4)
            }
        }

        if let barre = voicing.barre, barre.fret >= base {
            let row = barre.fret - base
            let first = min(x(barre.fromString), x(barre.toString))
            let last = max(x(barre.fromString), x(barre.toString))
            let rect = CGRect(x: first - radius, y: y(row: row) - radius, width: last - first + radius * 2, height: radius * 2)
            context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(accent))
            if showFingers {
                let label = Text("1")
                    .font(.system(size: radius * 1.15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inverse)
                context.draw(label, at: CGPoint(x: (first + last) / 2, y: y(row: row)))
            }
        }

        for string in 0..<6 {
            let fret = voicing.frets[string]
            guard fret > 0 else { continue }
            if let barre = voicing.barre, fret == barre.fret, string >= barre.fromString, string <= barre.toString {
                continue
            }
            let row = fret - base
            guard row >= 0, row < fretCount else { continue }
            let center = CGPoint(x: x(string), y: y(row: row))
            let circle = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: circle), with: .color(accent))
            let finger = voicing.fingers[string]
            if showFingers && finger > 0 {
                let label = Text("\(finger)")
                    .font(.system(size: radius * 1.15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inverse)
                context.draw(label, at: center)
            }
        }
    }
}

struct ChordCard: View {
    let chord: Chord
    var preferFlats: Bool? = nil
    var isHighlighted = false
    var soundingName: String? = nil

    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(spacing: 6) {
            Text(chord.name(preferFlats: preferFlats))
                .font(.headline.weight(.bold))
                .foregroundStyle(isHighlighted ? settings.accent.color : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let soundingName {
                Text("song.chords.soundsAs".localizedFormat(soundingName))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if let voicing = ChordLibrary.voicings(for: chord).first {
                ChordDiagramView(voicing: voicing, showFingers: false)
                    .frame(width: 74, height: 86)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .surface(cornerRadius: 18)
        .overlay {
            if isHighlighted {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(settings.accent.color, lineWidth: 2)
            }
        }
    }
}
