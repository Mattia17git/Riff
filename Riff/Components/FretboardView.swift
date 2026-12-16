import SwiftUI

struct FretboardView: View {
    let tuning: [Int]
    let highlighted: Set<Int>
    let root: Int?
    var fretCount = 15
    var capo = 0
    var showIntervals = false
    var preferFlats: Bool? = nil

    @Environment(AppSettings.self) private var settings

    private let fretWidth: CGFloat = 54
    private let openWidth: CGFloat = 42
    private let stringGap: CGFloat = 26
    private let top: CGFloat = 14

    private var boardWidth: CGFloat { openWidth + CGFloat(fretCount) * fretWidth + 14 }
    private var boardHeight: CGFloat { top + stringGap * 5 + 40 }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Canvas { context, size in
                draw(in: context, size: size)
            }
            .frame(width: boardWidth, height: boardHeight)
            .padding(.horizontal, 6)
        }
        .defaultScrollAnchor(settings.leftHanded ? .trailing : .leading)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func draw(in context: GraphicsContext, size: CGSize) {
        let accent = settings.accent.color
        let ink = Color.primary
        let leftHanded = settings.leftHanded
        let bottom = top + stringGap * 5

        func mirror(_ value: CGFloat) -> CGFloat {
            leftHanded ? size.width - value : value
        }

        func fretLine(_ fret: Int) -> CGFloat {
            openWidth + CGFloat(fret) * fretWidth
        }

        func noteX(_ fret: Int) -> CGFloat {
            fret == 0 ? openWidth / 2 : openWidth + (CGFloat(fret) - 0.5) * fretWidth
        }

        func stringY(_ string: Int) -> CGFloat {
            top + CGFloat(5 - string) * stringGap
        }

        let board = CGRect(x: min(mirror(openWidth), mirror(fretLine(fretCount))), y: top - 6, width: CGFloat(fretCount) * fretWidth, height: stringGap * 5 + 12)
        context.fill(Path(roundedRect: board, cornerRadius: 6), with: .color(ink.opacity(0.05)))

        for marker in [3, 5, 7, 9, 15, 17, 19, 21] where marker <= fretCount {
            let center = CGPoint(x: mirror(noteX(marker)), y: (top + bottom) / 2)
            context.fill(Path(ellipseIn: CGRect(x: center.x - 5, y: center.y - 5, width: 10, height: 10)), with: .color(ink.opacity(0.12)))
        }
        if fretCount >= 12 {
            for offset in [-stringGap, stringGap] {
                let center = CGPoint(x: mirror(noteX(12)), y: (top + bottom) / 2 + offset)
                context.fill(Path(ellipseIn: CGRect(x: center.x - 5, y: center.y - 5, width: 10, height: 10)), with: .color(ink.opacity(0.12)))
            }
        }

        for fret in 0...fretCount {
            var line = Path()
            line.move(to: CGPoint(x: mirror(fretLine(fret)), y: top - 6))
            line.addLine(to: CGPoint(x: mirror(fretLine(fret)), y: bottom + 6))
            context.stroke(line, with: .color(ink.opacity(fret == 0 ? 0.8 : 0.22)), lineWidth: fret == 0 ? 4 : 1.2)
        }

        for string in 0..<6 {
            var line = Path()
            line.move(to: CGPoint(x: mirror(fretLine(0)), y: stringY(string)))
            line.addLine(to: CGPoint(x: mirror(fretLine(fretCount)), y: stringY(string)))
            context.stroke(line, with: .color(ink.opacity(0.45)), lineWidth: 0.8 + CGFloat(5 - string) * 0.3)
        }

        for fret in [1, 3, 5, 7, 9, 12, 15, 17, 19, 21] where fret <= fretCount {
            let label = Text("\(fret)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(ink.opacity(0.45))
            context.draw(label, at: CGPoint(x: mirror(noteX(fret)), y: bottom + 22))
        }

        if capo > 0 && capo <= fretCount {
            let x = mirror(fretLine(capo) - fretWidth * 0.3)
            let bar = CGRect(x: x - 6, y: top - 10, width: 12, height: bottom - top + 20)
            context.fill(Path(roundedRect: bar, cornerRadius: 6), with: .color(ink.opacity(0.75)))
        }

        for string in 0..<min(6, tuning.count) {
            for fret in 0...fretCount {
                if capo > 0 && fret < capo { continue }
                let pitchClass = Notation.pitchClass(tuning[string] + fret)
                guard highlighted.contains(pitchClass) else { continue }
                let isRoot = pitchClass == root
                let center = CGPoint(x: mirror(noteX(fret)), y: stringY(string))
                let circle = CGRect(x: center.x - 11.5, y: center.y - 11.5, width: 23, height: 23)
                context.fill(Path(ellipseIn: circle), with: .color(isRoot ? accent : accent.opacity(0.22)))
                let text: String
                if showIntervals, let root {
                    text = Notation.intervalName(pitchClass - root)
                } else {
                    text = Notation.name(pitchClass, preferFlats: preferFlats)
                }
                let label = Text(text)
                    .font(.system(size: text.count > 2 ? 8.5 : 10, weight: .bold, design: .rounded))
                    .foregroundStyle(isRoot ? Color.inverse : ink)
                context.draw(label, at: center)
            }
        }
    }
}
