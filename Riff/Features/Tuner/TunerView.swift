import SwiftUI
import UIKit
import AVFoundation
import Observation

@MainActor
@Observable
final class TunerModel {
    enum Permission {
        case unknown
        case granted
        case denied
    }

    var permission: Permission = .unknown
    var autoDetect = true
    var selectedString = 0
    var activeString: Int?
    var cents: Double = 0
    var frequency: Double = 0
    var hasSignal = false
    var tunedStrings: Set<Int> = []
    var failed = false
    var tuning: Tuning = .standard
    var reference: Double = 440

    private let engine = TunerEngine()
    @ObservationIgnored private var smoothedCents: Double?
    @ObservationIgnored private var lastTarget: Int?
    @ObservationIgnored private var inTuneSince: Date?
    @ObservationIgnored private var lastSignal = Date.distantPast

    init() {
        engine.onEstimate = { [weak self] estimate in
            self?.handle(estimate)
        }
    }

    var isInTune: Bool {
        hasSignal && abs(cents) < 4
    }

    var displayString: Int {
        activeString ?? selectedString
    }

    func start() async {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            permission = .granted
        case .denied:
            permission = .denied
            return
        case .undetermined:
            let granted = await AVAudioApplication.requestRecordPermission()
            permission = granted ? .granted : .denied
            guard granted else { return }
        @unknown default:
            return
        }
        do {
            try engine.start()
            failed = false
        } catch {
            failed = true
        }
    }

    func stop() {
        engine.stop()
        hasSignal = false
    }

    func select(string: Int) {
        autoDetect = false
        selectedString = string
        activeString = string
        smoothedCents = nil
        inTuneSince = nil
        engine.playReference(frequency: Pitch.frequency(midi: Double(tuning.notes[string]), reference: reference))
    }

    func resetProgress() {
        tunedStrings = []
        activeString = nil
        smoothedCents = nil
    }

    private func handle(_ estimate: PitchEstimate?) {
        let now = Date()
        guard let estimate, estimate.clarity > 0.75 else {
            if now.timeIntervalSince(lastSignal) > 0.9 {
                hasSignal = false
                inTuneSince = nil
                smoothedCents = nil
            }
            return
        }
        let target = autoDetect ? nearestString(to: estimate.frequency) : selectedString
        let targetFrequency = Pitch.frequency(midi: Double(tuning.notes[target]), reference: reference)
        let raw = Pitch.cents(from: estimate.frequency, to: targetFrequency)
        guard abs(raw) < 650 else { return }

        lastSignal = now
        if lastTarget != target {
            smoothedCents = nil
            inTuneSince = nil
        }
        lastTarget = target
        let smoothed = smoothedCents.map { $0 * 0.65 + raw * 0.35 } ?? raw
        smoothedCents = smoothed
        frequency = estimate.frequency
        cents = smoothed
        activeString = target
        if autoDetect {
            selectedString = target
        }
        hasSignal = true

        if abs(smoothed) < 4 {
            if let since = inTuneSince {
                if now.timeIntervalSince(since) > 0.6 && !tunedStrings.contains(target) {
                    tunedStrings.insert(target)
                    Haptics.success()
                }
            } else {
                inTuneSince = now
            }
        } else {
            inTuneSince = nil
        }
    }

    private func nearestString(to frequency: Double) -> Int {
        var best = 0
        var bestDistance = Double.infinity
        for (index, note) in tuning.notes.enumerated() {
            let target = Pitch.frequency(midi: Double(note), reference: reference)
            let distance = abs(Pitch.cents(from: frequency, to: target))
            if distance < bestDistance {
                bestDistance = distance
                best = index
            }
        }
        return best
    }
}

struct TunerView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.openURL) private var openURL

    @State private var model = TunerModel()

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            ZStack {
                ThemedBackground()
                ScrollView {
                    VStack(spacing: 26) {
                        if model.permission == .denied {
                            StatusCard(
                                systemImage: "mic.slash.fill",
                                title: "tuner.permission.title".localized,
                                message: "tuner.permission.body".localized,
                                actionTitle: "tuner.permission.action".localized
                            ) {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    openURL(url)
                                }
                            }
                            .padding(.top, 40)
                        } else if model.failed {
                            StatusCard(
                                systemImage: "exclamationmark.triangle",
                                title: "tuner.error.title".localized,
                                message: "tuner.error.body".localized,
                                actionTitle: "common.retry".localized
                            ) {
                                Task { await model.start() }
                            }
                            .padding(.top, 40)
                        } else {
                            tunerContent
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("tab.tuner".localized)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("tuner.tuning".localized, selection: $settings.tunerTuningID) {
                            ForEach(Tuning.all) { tuning in
                                Text("\(tuning.name)  ·  \(tuning.summary)").tag(tuning.id)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(settings.tunerTuning.name)
                                .font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.bold))
                        }
                    }
                }
            }
        }
        .onAppear {
            model.tuning = settings.tunerTuning
            model.reference = settings.referencePitch
            Task { await model.start() }
        }
        .onDisappear {
            model.stop()
        }
        .onChange(of: settings.tunerTuningID) { _, _ in
            model.tuning = settings.tunerTuning
            model.resetProgress()
        }
        .onChange(of: settings.referencePitch) { _, value in
            model.reference = value
        }
    }

    private var tunerContent: some View {
        VStack(spacing: 24) {
            readout
                .padding(.top, 8)
            TunerGauge(cents: model.hasSignal ? model.cents : 0, isActive: model.hasSignal)
                .frame(height: 160)
            statusPill
            HeadstockView(
                tuning: model.tuning,
                active: model.hasSignal || !model.autoDetect ? model.displayString : nil,
                tuned: model.tunedStrings
            ) { string in
                Haptics.tap()
                model.select(string: string)
            }
            .padding(.vertical, 6)
            controls
        }
    }

    private var readout: some View {
        let string = model.displayString
        return VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(model.tuning.noteName(string: string))
                    .font(.system(size: 92, weight: .heavy, design: .rounded))
                Text("\(model.tuning.notes[string] / 12 - 1)")
                    .font(.title.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(model.isInTune ? Color.green : Color.primary)
            .animation(.smooth, value: model.isInTune)
            Text(model.hasSignal ? String(format: "%.1f Hz", model.frequency) : "tuner.listening".localized)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var statusPill: some View {
        let text: String
        let color: Color
        if !model.hasSignal {
            text = "tuner.play".localized
            color = .secondary
        } else if model.isInTune {
            text = "tuner.inTune".localized
            color = .green
        } else if model.cents < 0 {
            text = "tuner.tuneUp".localized + "  " + String(format: "%+.0f¢", model.cents)
            color = settings.accent.color
        } else {
            text = "tuner.tuneDown".localized + "  " + String(format: "%+.0f¢", model.cents)
            color = settings.accent.color
        }
        return Text(text)
            .font(.headline.monospacedDigit())
            .foregroundStyle(color)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .surface(cornerRadius: 20)
            .animation(.smooth, value: text)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                Haptics.selection()
                model.autoDetect.toggle()
            } label: {
                Label("tuner.auto".localized, systemImage: model.autoDetect ? "waveform.badge.magnifyingglass" : "hand.tap")
                    .foregroundStyle(model.autoDetect ? Color.white : Color.primary)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background {
                        Capsule().fill(model.autoDetect ? AnyShapeStyle(settings.accent.gradient) : AnyShapeStyle(Color.primary.opacity(0.08)))
                    }
            }
            .buttonStyle(PressableStyle())

            Button {
                Haptics.selection()
                model.resetProgress()
            } label: {
                Label("tuner.reset".localized, systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
            }
            .secondaryButton()

            Spacer(minLength: 0)

            Text("A4 = \(Int(settings.referencePitch)) Hz")
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

private struct TunerGauge: View {
    let cents: Double
    let isActive: Bool

    @Environment(AppSettings.self) private var settings

    private var angle: Double {
        max(-60, min(60, cents / 50 * 60))
    }

    private var needleColor: Color {
        guard isActive else { return Color.secondary }
        return abs(cents) < 4 ? Color.green : settings.accent.color
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let radius = min(width / 2 - 10, height - 10)
            let center = CGPoint(x: width / 2, y: height - 4)
            ZStack {
                Canvas { context, _ in
                    for step in -10...10 {
                        let degrees = Double(step) * 6
                        let major = step % 5 == 0
                        let inner = radius - (major ? 24 : 13)
                        var tick = Path()
                        tick.move(to: point(center, inner, degrees))
                        tick.addLine(to: point(center, radius, degrees))
                        let color: Color = step == 0 ? .green : Color.primary.opacity(major ? 0.5 : 0.2)
                        context.stroke(tick, with: .color(color), style: StrokeStyle(lineWidth: major ? 3 : 2, lineCap: .round))
                    }
                    var zone = Path()
                    zone.addArc(center: center, radius: radius + 9, startAngle: .degrees(-96), endAngle: .degrees(-84), clockwise: false)
                    context.stroke(zone, with: .color(Color.green.opacity(0.7)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    let flat = Text("♭").font(.title3.weight(.bold)).foregroundStyle(Color.secondary)
                    let sharp = Text("♯").font(.title3.weight(.bold)).foregroundStyle(Color.secondary)
                    context.draw(flat, at: point(center, radius - 44, -54))
                    context.draw(sharp, at: point(center, radius - 44, 54))
                }
                Capsule()
                    .fill(needleColor)
                    .frame(width: 5, height: radius - 4)
                    .rotationEffect(.degrees(angle), anchor: .bottom)
                    .position(x: center.x, y: center.y - (radius - 4) / 2)
                    .shadow(color: needleColor.opacity(0.5), radius: 8)
                Circle()
                    .fill(needleColor)
                    .frame(width: 18, height: 18)
                    .position(center)
            }
            .animation(.interpolatingSpring(stiffness: 140, damping: 16), value: angle)
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private func point(_ center: CGPoint, _ radius: CGFloat, _ degrees: Double) -> CGPoint {
        let radians = degrees * .pi / 180
        return CGPoint(x: center.x + radius * CGFloat(sin(radians)), y: center.y - radius * CGFloat(cos(radians)))
    }
}

private struct HeadstockView: View {
    let tuning: Tuning
    let active: Int?
    let tuned: Set<Int>
    let onSelect: (Int) -> Void

    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 16) {
            VStack(spacing: 22) {
                ForEach([2, 1, 0], id: \.self) { string in
                    peg(string)
                }
            }
            headstock
                .frame(width: 112, height: 236)
            VStack(spacing: 22) {
                ForEach([3, 4, 5], id: \.self) { string in
                    peg(string)
                }
            }
        }
        .environment(\.layoutDirection, settings.leftHanded ? .rightToLeft : .leftToRight)
    }

    private var headstock: some View {
        ZStack {
            HeadstockShape()
                .fill(LinearGradient(
                    colors: [Color(red: 0.36, green: 0.23, blue: 0.15), Color(red: 0.18, green: 0.11, blue: 0.07)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .shadow(color: Color.black.opacity(0.25), radius: 12, y: 8)
            Canvas { context, size in
                let mirrored = settings.leftHanded
                for string in 0..<6 {
                    let nutX = size.width * (0.33 + CGFloat(string) * 0.068)
                    let nut = CGPoint(x: mirrored ? size.width - nutX : nutX, y: size.height - 4)
                    let post = postPoint(string, size: size, mirrored: mirrored)
                    var line = Path()
                    line.move(to: nut)
                    line.addLine(to: post)
                    let highlighted = string == active
                    context.stroke(line, with: .color(highlighted ? settings.accent.color : Color.white.opacity(0.7)), lineWidth: highlighted ? 2.4 : 0.8 + CGFloat(5 - string) * 0.22)
                    let ring = CGRect(x: post.x - 7, y: post.y - 7, width: 14, height: 14)
                    context.fill(Path(ellipseIn: ring), with: .color(Color(white: 0.85)))
                    context.stroke(Path(ellipseIn: ring), with: .color(Color(white: 0.55)), lineWidth: 1)
                }
                let nutBar = CGRect(x: size.width * 0.27, y: size.height - 8, width: size.width * 0.46, height: 6)
                context.fill(Path(roundedRect: nutBar, cornerRadius: 2), with: .color(Color(white: 0.92)))
            }
        }
    }

    private func postPoint(_ string: Int, size: CGSize, mirrored: Bool) -> CGPoint {
        let rows: [CGFloat] = [0.74, 0.48, 0.22]
        let leftSide = string < 3
        let row = leftSide ? rows[string] : rows[5 - string]
        var x = leftSide ? size.width * 0.2 : size.width * 0.8
        if mirrored {
            x = size.width - x
        }
        return CGPoint(x: x, y: size.height * row)
    }

    private func peg(_ string: Int) -> some View {
        let isActive = string == active
        return Button {
            onSelect(string)
        } label: {
            ZStack {
                Circle()
                    .fill(isActive ? AnyShapeStyle(settings.accent.gradient) : AnyShapeStyle(Color.primary.opacity(0.08)))
                Text(tuning.noteName(string: string))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(isActive ? Color.white : Color.primary)
            }
            .frame(width: 58, height: 58)
            .overlay(alignment: .topTrailing) {
                if tuned.contains(string) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(Color.green)
                        .background(Circle().fill(Color(.systemBackground)).padding(2))
                        .offset(x: 4, y: -4)
                }
            }
            .scaleEffect(isActive ? 1.06 : 1)
            .animation(.spring(duration: 0.3), value: isActive)
        }
        .buttonStyle(PressableStyle())
    }
}

private struct HeadstockShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + width * 0.27, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + width * 0.04, y: rect.minY + height * 0.16))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - width * 0.04, y: rect.minY + height * 0.16), control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - width * 0.27, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
