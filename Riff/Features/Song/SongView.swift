import SwiftUI
import UIKit

private enum SongSection: String, CaseIterable, Identifiable {
    case play
    case lyrics

    var id: String { rawValue }

    var title: String { "song.section.\(rawValue)".localized }
}

struct SongView: View {
    let track: Track

    @Environment(AppSettings.self) private var settings
    @Environment(SpotifyService.self) private var spotify
    @Environment(LibraryStore.self) private var library
    @Environment(\.openURL) private var openURL

    @State private var model: SongModel
    @State private var preview = PreviewPlayer()
    @State private var clock = PlaybackClock()
    @State private var section: SongSection = .play
    @State private var playbackMessage: String?
    @State private var selectedChord: Chord?

    init(track: Track) {
        self.track = track
        _model = State(initialValue: SongModel(track: track))
    }

    var body: some View {
        ZStack {
            ThemedBackground()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 24) {
                        header
                        Picker("", selection: $section) {
                            ForEach(SongSection.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)

                        switch section {
                        case .play:
                            playContent
                        case .lyrics:
                            LyricsPanel(model: model, clock: clock, track: track, proxy: proxy)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
                .scrollIndicators(.hidden)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.tap()
                    library.toggleFavorite(track)
                } label: {
                    Image(systemName: library.isFavorite(track) ? "heart.fill" : "heart")
                        .foregroundStyle(library.isFavorite(track) ? settings.accent.color : Color.primary)
                }
                .accessibilityLabel("song.favorite".localized)
            }
            if let link = track.spotifyURL {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: link) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .task {
            library.record(track)
            await model.load()
        }
        .task {
            await clock.follow(spotify)
        }
        .onDisappear {
            preview.stop()
        }
        .sheet(item: $selectedChord) { chord in
            ChordDetailSheet(chord: chord, preferFlats: shapeFlats)
        }
    }

    private var header: some View {
        VStack(spacing: 16) {
            ArtworkView(url: track.artworkURL, cornerRadius: 28)
                .frame(width: 228, height: 228)
                .padding(.top, 8)

            VStack(spacing: 4) {
                Text(track.title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(track.artist)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 12) {
                Button {
                    Task { await playOnSpotify() }
                } label: {
                    Label(
                        clock.isPlaying(track) ? "song.pause".localized : "song.playSpotify".localized,
                        systemImage: clock.isPlaying(track) ? "pause.fill" : "play.fill"
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity)
                }
                .prominentButton()

                if let url = model.previewURL {
                    Button {
                        Haptics.tap()
                        preview.toggle(url)
                    } label: {
                        Label("song.preview".localized, systemImage: preview.isPlaying ? "pause.fill" : "waveform")
                            .lineLimit(1)
                            .padding(.vertical, 3)
                    }
                    .secondaryButton()
                    .fixedSize()
                }
            }

            if preview.loadedURL != nil {
                ProgressView(value: preview.progress)
                    .tint(settings.accent.color)
                    .animation(.linear(duration: 0.05), value: preview.progress)
            }

            if let playbackMessage {
                Text(playbackMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    @ViewBuilder
    private var playContent: some View {
        switch model.phase {
        case .loading:
            AnalyzingCard()
        case .unavailable:
            StatusCard(systemImage: "waveform.slash", title: "song.unavailable.title".localized, message: "song.unavailable.body".localized)
        case .failed:
            StatusCard(
                systemImage: "exclamationmark.triangle",
                title: "song.failed.title".localized,
                message: "song.failed.body".localized,
                actionTitle: "common.retry".localized
            ) {
                Task { await model.reload() }
            }
        case .ready:
            if let analysis = model.analysis, let option = model.selectedOption {
                readyContent(analysis: analysis, option: option)
            }
        }
    }

    private var shapeFlats: Bool? {
        guard let analysis = model.analysis, let option = model.selectedOption else { return nil }
        if option.kind == .powerChords { return analysis.key.prefersFlats }
        return analysis.key.transposed(by: option.shapeOffset).prefersFlats
    }

    private func activeSegment(_ analysis: SongAnalysis) -> ChordSegment? {
        guard preview.loadedURL != nil, preview.currentTime > 0 else { return nil }
        let time = preview.currentTime
        return analysis.segments.first { time >= $0.start && time < $0.end }
    }

    private func readyContent(analysis: SongAnalysis, option: PlayingOption) -> some View {
        let active = activeSegment(analysis)
        let activeShape = active.map { option.shape(for: $0.chord) }
        return VStack(spacing: 22) {
            if analysis.isVerified {
                Label("song.verified".localized, systemImage: "checkmark.seal.fill")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .surface(cornerRadius: 16)
            }
            factsGrid(analysis: analysis, option: option)
            waysSection(option: option)
            tuningCard(option: option)
            if option.capo > 0 {
                capoCard(option: option)
            }
            if analysis.isVerified {
                sheetSection(analysis: analysis, option: option)
            }
            chordsSection(analysis: analysis, option: option, activeShape: activeShape)
            if !analysis.segments.isEmpty {
                progressionSection(analysis: analysis, option: option, active: active)
            }
            strumSection(analysis: analysis, option: option)
            scaleSection(analysis: analysis, option: option)
            Text((analysis.isVerified ? "song.disclaimer.verified" : "song.disclaimer").localized)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
    }

    private func factsGrid(analysis: SongAnalysis, option: PlayingOption) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            InfoTile(title: "song.fact.key".localized, value: analysis.key.name, systemImage: "music.quarternote.3")
            InfoTile(
                title: "song.fact.tempo".localized,
                value: analysis.tempo > 0 ? "\(Int(analysis.tempo)) BPM" : "—",
                systemImage: "metronome"
            ) {
                guard analysis.tempo > 0 else { return }
                settings.metronomeTempo = analysis.tempo
                settings.selectedTab = .metronome
            }
            InfoTile(
                title: "song.fact.capo".localized,
                value: option.capo > 0 ? "song.capo.fret".localizedFormat(option.capo) : "song.capo.none".localized,
                systemImage: "ruler"
            )
            InfoTile(title: "song.fact.tuning".localized, value: option.tuning.name, systemImage: "tuningfork") {
                settings.tunerTuningID = option.tuning.id
                settings.selectedTab = .tuner
            }
        }
    }

    private func waysSection(option selected: PlayingOption) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "song.ways.title".localized, subtitle: "song.ways.subtitle".localized)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(model.options) { option in
                        Button {
                            Haptics.selection()
                            withAnimation(.smooth) { model.selectedOptionID = option.id }
                        } label: {
                            WayCard(option: option, isSelected: option.id == selected.id, preferFlats: flats(for: option))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
            .scrollClipDisabled()
            .padding(.horizontal, -20)
        }
    }

    private func flats(for option: PlayingOption) -> Bool? {
        guard let analysis = model.analysis else { return nil }
        if option.kind == .powerChords { return analysis.key.prefersFlats }
        return analysis.key.transposed(by: option.shapeOffset).prefersFlats
    }

    private func tuningCard(option: PlayingOption) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                SectionHeader(title: "song.tuning.title".localized, subtitle: option.tuning.name)
                Button {
                    settings.tunerTuningID = option.tuning.id
                    settings.selectedTab = .tuner
                } label: {
                    Label("song.tuning.open".localized, systemImage: "tuningfork")
                        .lineLimit(1)
                }
                .secondaryButton()
                .fixedSize()
            }
            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { string in
                    VStack(spacing: 2) {
                        Text(option.tuning.noteName(string: string))
                            .font(.headline.weight(.bold))
                        Text("\(6 - string)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        option.tuning.notes[string] != Tuning.standard.notes[string] ? settings.accent.color.opacity(0.18) : Color.primary.opacity(0.06),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            if option.tuning.id != Tuning.standard.id {
                Label("tuning.\(option.tuning.id).hint".localized, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .surface()
    }

    private func capoCard(option: PlayingOption) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "song.capo.title".localized, subtitle: "song.capo.subtitle".localizedFormat(option.capo))
            FretboardView(tuning: option.tuning.notes, highlighted: [], root: nil, fretCount: max(7, option.capo + 2), capo: option.capo)
        }
        .padding(18)
        .surface()
    }

    private func chordsSection(analysis: SongAnalysis, option: PlayingOption, activeShape: Chord?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "song.chords.title".localized, subtitle: "song.chords.subtitle".localized)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                ForEach(option.shapes) { chord in
                    Button {
                        Haptics.tap()
                        selectedChord = chord
                    } label: {
                        ChordCard(
                            chord: chord,
                            preferFlats: flats(for: option),
                            isHighlighted: chord == activeShape,
                            soundingName: option.kind == .powerChords || option.shapeOffset == 0 ? nil : chord.transposed(by: -option.shapeOffset).name(preferFlats: analysis.key.prefersFlats)
                        )
                    }
                    .buttonStyle(PressableStyle())
                    .foregroundStyle(Color.primary)
                }
            }
        }
    }

    private func progressionSection(analysis: SongAnalysis, option: PlayingOption, active: ChordSegment?) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                SectionHeader(title: "song.progression.title".localized, subtitle: "song.progression.subtitle".localized)
                if let url = model.previewURL {
                    Button {
                        Haptics.tap()
                        preview.toggle(url)
                    } label: {
                        Image(systemName: preview.isPlaying ? "pause.fill" : "play.fill")
                            .font(.headline)
                            .frame(width: 22, height: 22)
                    }
                    .secondaryButton()
                }
            }
            FlowLayout(spacing: 8) {
                ForEach(analysis.segments) { segment in
                    let isActive = segment == active
                    Button {
                        Haptics.selection()
                        if let url = model.previewURL {
                            preview.play(url, from: segment.start)
                        }
                    } label: {
                        Text(option.shape(for: segment.chord).name(preferFlats: flats(for: option)))
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .foregroundStyle(isActive ? Color.inverse : Color.primary)
                            .background {
                                Capsule().fill(isActive ? AnyShapeStyle(Color.primary) : AnyShapeStyle(Color(uiColor: .secondarySystemBackground)))
                            }
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .animation(.smooth(duration: 0.2), value: active)
        }
        .padding(18)
        .surface()
    }

    private func sheetSection(analysis: SongAnalysis, option: PlayingOption) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "song.sheet.title".localized, subtitle: "song.sheet.subtitle".localized)
            ForEach(Array(analysis.sections.enumerated()), id: \.offset) { _, section in
                VStack(alignment: .leading, spacing: 8) {
                    Text(("sheet." + section.name).localized.uppercased())
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    FlowLayout(spacing: 8) {
                        ForEach(Array(section.chords.enumerated()), id: \.offset) { _, chord in
                            Button {
                                Haptics.tap()
                                selectedChord = option.shape(for: chord)
                            } label: {
                                Text(option.shape(for: chord).name(preferFlats: flats(for: option)))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Color.primary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .surface()
    }

    private func strumSection(analysis: SongAnalysis, option: PlayingOption) -> some View {
        let patterns = StrumPattern.recommended(tempo: analysis.tempo, powerChords: option.kind == .powerChords)
        let index = min(model.strumIndex, patterns.count - 1)
        return VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "song.strum.title".localized, subtitle: patterns[index].name)
            StrumPatternView(pattern: patterns[index])
            HStack(spacing: 8) {
                ForEach(patterns.indices, id: \.self) { position in
                    Chip(title: patterns[position].name, isSelected: position == index) {
                        withAnimation(.smooth) { model.strumIndex = position }
                    }
                }
            }
        }
        .padding(18)
        .surface()
    }

    private func scaleSection(analysis: SongAnalysis, option: PlayingOption) -> some View {
        let scale: ScaleType = analysis.key.isMinor ? .minorPentatonic : .majorPentatonic
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "song.scale.title".localized, subtitle: "\(analysis.key.name) · \(scale.name)")
            FretboardView(
                tuning: option.tuning.notes,
                highlighted: scale.pitchClasses(root: analysis.key.tonic),
                root: analysis.key.tonic,
                fretCount: 15,
                capo: option.capo,
                preferFlats: analysis.key.prefersFlats
            )
        }
        .padding(18)
        .surface()
    }

    private func playOnSpotify() async {
        playbackMessage = nil
        if clock.isPlaying(track) {
            try? await spotify.pause()
            return
        }
        preview.pause()
        guard spotify.isConnected else {
            openInSpotify()
            return
        }
        do {
            if track.spotifyURI != nil {
                try await spotify.play(track)
            } else if let match = try await spotify.search("\(track.primaryArtist) \(TextMatching.cleanTitle(track.title))").first {
                try await spotify.play(match)
            } else {
                openInSpotify()
                return
            }
            Haptics.success()
        } catch SpotifyError.noActiveDevice {
            playbackMessage = "song.noDevice".localized
            openInSpotify()
        } catch SpotifyError.premiumRequired {
            playbackMessage = "song.premium".localized
            openInSpotify()
        } catch {
            openInSpotify()
        }
    }

    private func openInSpotify() {
        if let id = track.spotifyID, let appURL = URL(string: "spotify:track:\(id)") {
            let webURL = track.spotifyURL
            openURL(appURL) { accepted in
                if !accepted, let webURL {
                    openURL(webURL)
                }
            }
            return
        }
        if let url = track.spotifySearchURL {
            openURL(url)
        }
    }
}

private struct WayCard: View {
    let option: PlayingOption
    let isSelected: Bool
    let preferFlats: Bool?

    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(option.title)
                    .font(.headline)
                Spacer(minLength: 6)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(settings.accent.color)
                }
            }
            Text(option.setupSummary)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(option.shapes.prefix(6).map { $0.name(preferFlats: preferFlats) }.joined(separator: " · "))
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            VStack(alignment: .leading, spacing: 4) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.08))
                        Capsule()
                            .fill(settings.accent.gradient)
                            .frame(width: proxy.size.width * option.levelValue)
                    }
                }
                .frame(height: 6)
                Text(option.level)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(Color.primary)
        .padding(16)
        .frame(width: 230, alignment: .leading)
        .surface(cornerRadius: 22, interactive: true)
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(isSelected ? settings.accent.color : Color.clear, lineWidth: 2)
        }
    }
}

private struct AnalyzingCard: View {
    var body: some View {
        VStack(spacing: 14) {
            RiffLogo(size: 64, animated: true)
            Text("song.analyzing.title".localized)
                .font(.headline)
            Text("song.analyzing.body".localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .surface()
    }
}

struct ChordDetailSheet: View {
    let chord: Chord
    var preferFlats: Bool?

    @Environment(AppSettings.self) private var settings
    @State private var index = 0

    var body: some View {
        VStack(spacing: 18) {
            Text(chord.name(preferFlats: preferFlats))
                .font(.system(size: 42, weight: .heavy, design: .rounded))
                .padding(.top, 24)
            Text(chord.pitchClasses.map { Notation.name($0, preferFlats: preferFlats) }.joined(separator: " · "))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            VoicingPager(chord: chord, index: $index)
            Button {
                strum()
            } label: {
                Label("chords.play".localized, systemImage: "speaker.wave.2.fill")
                    .frame(maxWidth: .infinity)
            }
            .prominentButton()
            .padding(.horizontal, 24)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .background(ThemedBackground())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func strum() {
        let voicings = ChordLibrary.voicings(for: chord)
        guard !voicings.isEmpty else { return }
        let voicing = voicings[min(index, voicings.count - 1)]
        Haptics.tap()
        SoundBoard.shared.strum(midiNotes: voicing.midiNotes(tuning: Tuning.standard.notes), reference: settings.referencePitch)
    }
}

struct VoicingPager: View {
    let chord: Chord
    @Binding var index: Int
    var diagramSize = CGSize(width: 180, height: 220)

    @Environment(AppSettings.self) private var settings

    var body: some View {
        let voicings = ChordLibrary.voicings(for: chord)
        let current = voicings.isEmpty ? 0 : min(index, voicings.count - 1)
        VStack(spacing: 12) {
            if voicings.isEmpty {
                Text("—")
                    .font(.largeTitle)
                    .frame(width: diagramSize.width, height: diagramSize.height)
            } else {
                HStack(spacing: 8) {
                    Button {
                        Haptics.selection()
                        withAnimation(.smooth) { index = max(0, current - 1) }
                    } label: {
                        Image(systemName: "chevron.backward")
                            .font(.headline)
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(PressableStyle())
                    .opacity(current > 0 ? 1 : 0.25)
                    .disabled(current == 0)

                    ChordDiagramView(voicing: voicings[current])
                        .frame(width: diagramSize.width, height: diagramSize.height)
                        .id(voicings[current].id)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))

                    Button {
                        Haptics.selection()
                        withAnimation(.smooth) { index = min(voicings.count - 1, current + 1) }
                    } label: {
                        Image(systemName: "chevron.forward")
                            .font(.headline)
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(PressableStyle())
                    .opacity(current < voicings.count - 1 ? 1 : 0.25)
                    .disabled(current >= voicings.count - 1)
                }
                .foregroundStyle(Color.primary)

                HStack(spacing: 6) {
                    ForEach(voicings.indices, id: \.self) { position in
                        Capsule()
                            .fill(position == current ? settings.accent.color : Color.primary.opacity(0.2))
                            .frame(width: position == current ? 18 : 7, height: 7)
                    }
                }
                Text(voicings[current].baseFret == 1 ? "chords.position.open".localized : "chords.position.fret".localizedFormat(voicings[current].baseFret))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 24).onEnded { value in
                guard !voicings.isEmpty else { return }
                if value.translation.width < -40 {
                    withAnimation(.smooth) { index = min(voicings.count - 1, current + 1) }
                } else if value.translation.width > 40 {
                    withAnimation(.smooth) { index = max(0, current - 1) }
                }
            }
        )
    }
}

private struct LyricsPanel: View {
    let model: SongModel
    let clock: PlaybackClock
    let track: Track
    let proxy: ScrollViewProxy

    @Environment(SpotifyService.self) private var spotify

    var body: some View {
        switch model.lyricsPhase {
        case .loading:
            ProgressView()
                .padding(.top, 40)
        case .missing, .failed:
            StatusCard(systemImage: "text.quote", title: "lyrics.missing.title".localized, message: "lyrics.missing.body".localized)
        case .ready(let lyrics):
            if lyrics.isInstrumental {
                StatusCard(systemImage: "pianokeys", title: "lyrics.instrumental.title".localized, message: "lyrics.instrumental.body".localized)
            } else {
                content(lyrics)
            }
        }
    }

    private func content(_ lyrics: Lyrics) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            syncBadge(lyrics)
            if lyrics.isSynced {
                TimelineView(.periodic(from: .now, by: 0.25)) { context in
                    LyricsLines(
                        lines: lyrics.lines,
                        activeID: activeLine(in: lyrics.lines, at: clock.position(for: track, at: context.date)),
                        proxy: proxy
                    )
                }
            } else {
                LyricsLines(lines: lyrics.lines, activeID: nil, proxy: proxy)
            }
            Text("lyrics.credit".localized)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func activeLine(in lines: [LyricLine], at position: Double?) -> Int? {
        guard let position else { return nil }
        var active: Int?
        for line in lines {
            guard let time = line.time else { continue }
            if time <= position + 0.25 {
                active = line.id
            } else {
                break
            }
        }
        return active
    }

    private func syncBadge(_ lyrics: Lyrics) -> some View {
        let following = lyrics.isSynced && clock.matches(track)
        let text: String
        if !lyrics.isSynced {
            text = "lyrics.unsynced".localized
        } else if following {
            text = "lyrics.following".localized
        } else if spotify.isConnected {
            text = "lyrics.playToSync".localized
        } else {
            text = "lyrics.connectToSync".localized
        }
        return Label(text, systemImage: following ? "waveform" : "music.mic")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(following ? SpotifyBrand.green : Color.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .surface(cornerRadius: 16)
    }
}

private struct LyricsLines: View {
    let lines: [LyricLine]
    let activeID: Int?
    let proxy: ScrollViewProxy

    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(lines) { line in
                Text(line.text.isEmpty ? "♪" : line.text)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(color(for: line))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id("lyric-\(line.id)")
            }
        }
        .animation(.smooth(duration: 0.3), value: activeID)
        .onChange(of: activeID) { _, newValue in
            guard let newValue else { return }
            withAnimation(.smooth(duration: 0.6)) {
                proxy.scrollTo("lyric-\(newValue)", anchor: .center)
            }
        }
    }

    private func color(for line: LyricLine) -> Color {
        guard let activeID else { return Color.primary }
        if line.id == activeID { return settings.accent.color }
        if line.id < activeID { return Color.secondary.opacity(0.7) }
        return Color.primary.opacity(0.85)
    }
}
