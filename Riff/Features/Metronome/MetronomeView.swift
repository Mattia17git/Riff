import SwiftUI
import Observation

@MainActor
@Observable
final class MetronomeModel {
    var isPlaying = false
    var beatsPerBar = 4
    var currentBeat = -1

    private let engine = MetronomeEngine()
    @ObservationIgnored private var taps: [Date] = []

    init() {
        engine.onBeat = { [weak self] beat in
            self?.currentBeat = beat
            Haptics.beat(accent: beat == 0)
        }
    }

    func toggle(tempo: Double) {
        if isPlaying {
            stop()
        } else {
            start(tempo: tempo)
        }
    }

    func start(tempo: Double) {
        engine.configure(tempo: tempo, beatsPerBar: beatsPerBar)
        do {
            try engine.start()
            isPlaying = true
        } catch {
            isPlaying = false
        }
    }

    func stop() {
        engine.stop()
        isPlaying = false
        currentBeat = -1
    }

    func update(tempo: Double) {
        engine.configure(tempo: tempo, beatsPerBar: beatsPerBar)
    }

    func tap() -> Double? {
        let now = Date()
        taps = taps.filter { now.timeIntervalSince($0) < 2.5 }
        taps.append(now)
        guard taps.count >= 2 else { return nil }
        var intervals: [Double] = []
        for index in 1..<taps.count {
            intervals.append(taps[index].timeIntervalSince(taps[index - 1]))
        }
        let average = intervals.reduce(0, +) / Double(intervals.count)
        guard average > 0 else { return nil }
        return max(40, min(240, (60 / average).rounded()))
    }
}

struct MetronomeView: View {
    @Environment(AppSettings.self) private var settings

    @State private var model = MetronomeModel()

    private let signatures = [2, 3, 4, 6]

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            ZStack {
                ThemedBackground()
                ScrollView {
                    VStack(spacing: 30) {
                        beatIndicator
                            .padding(.top, 20)
                        tempoDisplay
                        tempoControls
                        Picker("metronome.signature".localized, selection: $model.beatsPerBar) {
                            ForEach(signatures, id: \.self) { beats in
                                Text(verbatim: beats == 6 ? "6/8" : "\(beats)/4").tag(beats)
                            }
                        }
                        .pickerStyle(.segmented)
                        actions
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("tab.metronome".localized)
        }
        .onChange(of: settings.metronomeTempo) { _, value in
            model.update(tempo: value)
        }
        .onChange(of: model.beatsPerBar) { _, _ in
            model.update(tempo: settings.metronomeTempo)
        }
    }

    private var beatIndicator: some View {
        HStack(spacing: 14) {
            ForEach(0..<model.beatsPerBar, id: \.self) { beat in
                let isCurrent = beat == model.currentBeat
                Circle()
                    .fill(isCurrent ? AnyShapeStyle(settings.accent.gradient) : AnyShapeStyle(Color.primary.opacity(0.1)))
                    .frame(width: beat == 0 ? 30 : 22, height: beat == 0 ? 30 : 22)
                    .scaleEffect(isCurrent ? 1.25 : 1)
                    .shadow(color: isCurrent ? settings.accent.color.opacity(0.6) : Color.clear, radius: 12)
                    .animation(.spring(duration: 0.18), value: model.currentBeat)
            }
        }
        .frame(height: 44)
        .environment(\.layoutDirection, .leftToRight)
    }

    private var tempoDisplay: some View {
        VStack(spacing: 4) {
            Text("\(Int(settings.metronomeTempo))")
                .font(.system(size: 104, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: settings.metronomeTempo))
                .animation(.smooth(duration: 0.2), value: settings.metronomeTempo)
            Text("BPM · \(marking)")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }

    private var marking: String {
        let tempo = settings.metronomeTempo
        switch tempo {
        case ..<60: return "Largo"
        case ..<76: return "Adagio"
        case ..<108: return "Andante"
        case ..<120: return "Moderato"
        case ..<156: return "Allegro"
        case ..<176: return "Vivace"
        default: return "Presto"
        }
    }

    private var tempoControls: some View {
        @Bindable var settings = settings
        return HStack(spacing: 16) {
            stepButton(systemImage: "minus", delta: -1)
            Slider(value: $settings.metronomeTempo, in: 40...240, step: 1)
                .tint(settings.accent.color)
            stepButton(systemImage: "plus", delta: 1)
        }
        .padding(16)
        .surface()
    }

    private func stepButton(systemImage: String, delta: Double) -> some View {
        Button {
            Haptics.selection()
            settings.metronomeTempo = max(40, min(240, settings.metronomeTempo + delta))
        } label: {
            Image(systemName: systemImage)
                .font(.headline.weight(.bold))
                .foregroundStyle(Color.primary)
                .frame(width: 44, height: 44)
                .background(Color.primary.opacity(0.08), in: Circle())
        }
        .buttonStyle(PressableStyle())
    }

    private var actions: some View {
        HStack(spacing: 24) {
            Button {
                Haptics.tap()
                if let tempo = model.tap() {
                    settings.metronomeTempo = tempo
                }
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "hand.tap.fill")
                        .font(.title2)
                    Text("metronome.tap".localized)
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.primary)
                .frame(width: 88, height: 88)
                .surface(cornerRadius: 44, interactive: true)
            }
            .buttonStyle(PressableStyle())

            Button {
                Haptics.tap()
                model.toggle(tempo: settings.metronomeTempo)
            } label: {
                Image(systemName: model.isPlaying ? "stop.fill" : "play.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(Color.inverse)
                    .frame(width: 112, height: 112)
                    .background(settings.accent.gradient, in: Circle())
                    .shadow(color: settings.accent.color.opacity(0.45), radius: 20, y: 10)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(model.isPlaying ? "metronome.stop".localized : "metronome.start".localized)
        }
    }
}
