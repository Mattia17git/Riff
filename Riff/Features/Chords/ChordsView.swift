import SwiftUI

private enum ChordsMode: String, CaseIterable, Identifiable {
    case chords
    case scales

    var id: String { rawValue }

    var title: String { "chords.mode.\(rawValue)".localized }
}

struct ChordsView: View {
    @Environment(AppSettings.self) private var settings

    @State private var mode: ChordsMode = .chords
    @State private var root = 0
    @State private var quality: ChordQuality = .major
    @State private var scale: ScaleType = .minorPentatonic
    @State private var voicingIndex = 0
    @State private var showIntervals = false

    private var chord: Chord { Chord(root: root, quality: quality) }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemedBackground()
                ScrollView {
                    VStack(spacing: 22) {
                        Picker("", selection: $mode) {
                            ForEach(ChordsMode.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 20)

                        rootPicker

                        switch mode {
                        case .chords:
                            chordContent
                        case .scales:
                            scaleContent
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("tab.chords".localized)
        }
        .onChange(of: root) { _, _ in voicingIndex = 0 }
        .onChange(of: quality) { _, _ in voicingIndex = 0 }
    }

    private var rootPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<12, id: \.self) { pitch in
                    Chip(title: Notation.name(pitch), isSelected: pitch == root) {
                        withAnimation(.smooth) { root = pitch }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private var chordContent: some View {
        VStack(spacing: 22) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ChordQuality.allCases) { item in
                        Chip(title: item.label, isSelected: item == quality) {
                            withAnimation(.smooth) { quality = item }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }

            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(chord.name())
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .contentTransition(.opacity)
                    HStack(spacing: 14) {
                        ForEach(quality.intervals, id: \.self) { interval in
                            VStack(spacing: 2) {
                                Text(Notation.name(root + interval))
                                    .font(.subheadline.weight(.bold))
                                Text(Notation.intervalName(interval))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                VoicingPager(chord: chord, index: $voicingIndex, diagramSize: CGSize(width: 190, height: 230))
                Button {
                    strum()
                } label: {
                    Label("chords.play".localized, systemImage: "speaker.wave.2.fill")
                        .frame(maxWidth: .infinity)
                }
                .prominentButton()
            }
            .padding(20)
            .surface()
            .padding(.horizontal, 20)

            fretboardCard(
                title: "chords.fretboard.title".localized,
                subtitle: "chords.fretboard.subtitle".localized,
                highlighted: Set(chord.pitchClasses)
            )
        }
    }

    private var scaleContent: some View {
        VStack(spacing: 22) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ScaleType.allCases) { item in
                        Chip(title: item.name, isSelected: item == scale) {
                            withAnimation(.smooth) { scale = item }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("\(Notation.name(root)) \(scale.name)")
                    .font(.title2.weight(.bold))
                HStack(spacing: 10) {
                    ForEach(scale.intervals, id: \.self) { interval in
                        VStack(spacing: 2) {
                            Text(Notation.name(root + interval))
                                .font(.subheadline.weight(.bold))
                            Text(Notation.intervalName(interval))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                Button {
                    playScale()
                } label: {
                    Label("chords.playScale".localized, systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .secondaryButton()
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surface()
            .padding(.horizontal, 20)

            fretboardCard(
                title: "chords.fretboard.scaleTitle".localized,
                subtitle: "chords.fretboard.scaleSubtitle".localized,
                highlighted: scale.pitchClasses(root: root)
            )
        }
    }

    private func fretboardCard(title: String, subtitle: String, highlighted: Set<Int>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                SectionHeader(title: title, subtitle: subtitle)
                Chip(title: "chords.intervals".localized, isSelected: showIntervals) {
                    withAnimation(.smooth) { showIntervals.toggle() }
                }
            }
            FretboardView(
                tuning: Tuning.standard.notes,
                highlighted: highlighted,
                root: root,
                fretCount: 15,
                showIntervals: showIntervals
            )
        }
        .padding(18)
        .surface()
        .padding(.horizontal, 20)
    }

    private func strum() {
        let voicings = ChordLibrary.voicings(for: chord)
        guard !voicings.isEmpty else { return }
        let voicing = voicings[min(voicingIndex, voicings.count - 1)]
        Haptics.tap()
        SoundBoard.shared.strum(midiNotes: voicing.midiNotes(tuning: Tuning.standard.notes), reference: settings.referencePitch)
    }

    private func playScale() {
        Haptics.tap()
        let base = 52 + Notation.pitchClass(root - 4)
        var notes = scale.intervals.map { base + $0 }
        notes.append(base + 12)
        SoundBoard.shared.strum(midiNotes: notes, reference: settings.referencePitch, spread: 0.28)
    }
}
