@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)

package app.riff.guitar.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.VolumeUp
import androidx.compose.material.icons.rounded.Error
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.FavoriteBorder
import androidx.compose.material.icons.rounded.GraphicEq
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Key
import androidx.compose.material.icons.rounded.Lyrics
import androidx.compose.material.icons.rounded.MusicOff
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.Piano
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material.icons.rounded.Speed
import androidx.compose.material.icons.rounded.Straighten
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material.icons.rounded.Verified
import androidx.compose.material3.AssistChip
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.riff.guitar.audio.ChordSegment
import app.riff.guitar.audio.PreviewPlayer
import app.riff.guitar.audio.SongAnalysis
import app.riff.guitar.audio.SongAnalyzer
import app.riff.guitar.audio.SoundBoard
import app.riff.guitar.core.AppTab
import app.riff.guitar.core.loc
import app.riff.guitar.core.locf
import app.riff.guitar.music.Arranger
import app.riff.guitar.music.Chord
import app.riff.guitar.music.ChordLibrary
import app.riff.guitar.music.Notation
import app.riff.guitar.music.OptionKind
import app.riff.guitar.music.PlayingOption
import app.riff.guitar.music.ScaleType
import app.riff.guitar.music.SongBook
import app.riff.guitar.music.StrumPattern
import app.riff.guitar.music.Tuning
import app.riff.guitar.services.CatalogService
import app.riff.guitar.services.Http
import app.riff.guitar.services.Links
import app.riff.guitar.services.LyricLine
import app.riff.guitar.services.Lyrics
import app.riff.guitar.services.LyricsService
import app.riff.guitar.services.PlaybackSnapshot
import app.riff.guitar.services.SpotifyException
import app.riff.guitar.services.TextMatching
import app.riff.guitar.services.Track
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

class SongModel(val track: Track) {
    enum class Phase { LOADING, READY, UNAVAILABLE, FAILED }
    enum class LyricsPhase { LOADING, READY, MISSING }

    var phase by mutableStateOf(Phase.LOADING)
    var analysis by mutableStateOf<SongAnalysis?>(null)
    var options by mutableStateOf<List<PlayingOption>>(emptyList())
    var selectedOptionId by mutableStateOf<String?>(null)
    var previewUrl by mutableStateOf<String?>(null)
    var lyrics by mutableStateOf<Lyrics?>(null)
    var lyricsPhase by mutableStateOf(LyricsPhase.LOADING)
    var strumIndex by mutableIntStateOf(0)

    val selectedOption: PlayingOption? get() = options.firstOrNull { it.id == selectedOptionId } ?: options.firstOrNull()

    suspend fun load(cacheDirectory: File) = coroutineScope {
        launch { loadLyrics() }
        loadAnalysis(cacheDirectory)
    }

    suspend fun reload(cacheDirectory: File) {
        cache.remove(track.id)
        loadAnalysis(cacheDirectory)
    }

    private suspend fun loadAnalysis(cacheDirectory: File) {
        SongBook.match(track)?.let { sheet ->
            apply(sheet.analysis, null)
            previewUrl = CatalogService.previewUrl(track)
            return
        }
        cache[track.id]?.let { (result, preview) ->
            apply(result, preview)
            return
        }
        phase = Phase.LOADING
        val preview = CatalogService.previewUrl(track)
        if (preview == null) {
            phase = Phase.UNAVAILABLE
            return
        }
        previewUrl = preview
        try {
            val file = Http.download(preview, cacheDirectory)
            val result = withContext(Dispatchers.Default) {
                try {
                    SongAnalyzer.analyze(file)
                } finally {
                    file.delete()
                }
            }
            cache[track.id] = result to preview
            apply(result, preview)
        } catch (error: Exception) {
            phase = Phase.FAILED
        }
    }

    private fun apply(result: SongAnalysis, preview: String?) {
        analysis = result
        if (preview != null) previewUrl = preview
        options = Arranger.options(result.chords, result.key, result.capo)
        if (options.none { it.id == selectedOptionId }) selectedOptionId = options.firstOrNull()?.id
        phase = if (result.chords.isEmpty()) Phase.FAILED else Phase.READY
    }

    private suspend fun loadLyrics() {
        lyricsPhase = LyricsPhase.LOADING
        val found = runCatching { LyricsService.lyrics(track) }.getOrNull()
        lyrics = found
        lyricsPhase = if (found != null) LyricsPhase.READY else LyricsPhase.MISSING
    }

    companion object {
        private val cache = HashMap<String, Pair<SongAnalysis, String>>()
    }
}

private fun PlaybackSnapshot?.matches(track: Track): Boolean {
    val current = this?.track ?: return false
    if (current.id == track.id) return true
    return TextMatching.normalize(current.title) == TextMatching.normalize(track.title) &&
        TextMatching.normalize(current.primaryArtist) == TextMatching.normalize(track.primaryArtist)
}

@Composable
fun SongScreen(track: Track, onBack: () -> Unit) {
    val container = app()
    val settings = container.settings
    val spotify = container.spotify
    val library = container.library
    val context = LocalContext.current
    val haptics = rememberHaptics()
    val scope = rememberCoroutineScope()
    val model = remember(track) { SongModel(track) }
    val preview = remember { PreviewPlayer() }
    var lyricsTab by remember { mutableStateOf(false) }
    var playbackMessage by remember { mutableStateOf<String?>(null) }
    var selectedChord by remember { mutableStateOf<Chord?>(null) }
    var snapshot by remember { mutableStateOf<PlaybackSnapshot?>(null) }
    val listState = rememberLazyListState()

    LaunchedEffect(track) {
        library.record(track)
        model.load(context.cacheDir)
    }
    LaunchedEffect(Unit) {
        while (true) {
            preview.tick()
            delay(60)
        }
    }
    LaunchedEffect(spotify.isConnected) {
        while (spotify.isConnected) {
            snapshot = runCatching { spotify.playback() }.getOrNull()
            delay(2000)
        }
        snapshot = null
    }
    DisposableEffect(Unit) { onDispose { preview.release() } }

    val playingHere = snapshot.matches(track) && snapshot?.isPlaying == true

    ScreenScaffold(
        title = track.title,
        large = false,
        onBack = onBack,
        actions = {
            IconButton(onClick = {
                haptics.tap()
                library.toggleFavorite(track)
            }) {
                Icon(if (library.isFavorite(track)) Icons.Rounded.Favorite else Icons.Rounded.FavoriteBorder, contentDescription = "song.favorite".loc())
            }
            track.spotifyUrl?.let { url ->
                IconButton(onClick = { Links.share(context, url) }) { Icon(Icons.Rounded.Share, contentDescription = null) }
            }
        }
    ) { padding ->
        LazyColumn(
            state = listState,
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = padding.calculateTopPadding(), bottom = 40.dp),
            verticalArrangement = Arrangement.spacedBy(18.dp)
        ) {
            item {
                Header(
                    track = track,
                    playingHere = playingHere,
                    preview = preview,
                    previewUrl = model.previewUrl,
                    message = playbackMessage,
                    onPlay = {
                        scope.launch {
                            playbackMessage = null
                            if (playingHere) {
                                runCatching { spotify.pause() }
                                return@launch
                            }
                            preview.pause()
                            if (!spotify.isConnected) {
                                Links.openInSpotify(context, track)
                                return@launch
                            }
                            try {
                                val target = if (track.spotifyUri != null) track else spotify.search("${track.primaryArtist} ${TextMatching.cleanTitle(track.title)}").firstOrNull()
                                if (target == null) {
                                    Links.openInSpotify(context, track)
                                } else {
                                    spotify.play(target)
                                    haptics.success()
                                }
                            } catch (error: SpotifyException) {
                                playbackMessage = when (error.reason) {
                                    SpotifyException.Reason.DEVICE -> "song.noDevice".loc()
                                    SpotifyException.Reason.PREMIUM -> "song.premium".loc()
                                    else -> null
                                }
                                Links.openInSpotify(context, track)
                            } catch (error: Exception) {
                                Links.openInSpotify(context, track)
                            }
                        }
                    }
                )
            }
            item {
                SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                    listOf(false, true).forEachIndexed { index, lyrics ->
                        SegmentedButton(
                            selected = lyricsTab == lyrics,
                            onClick = { lyricsTab = lyrics },
                            shape = SegmentedButtonDefaults.itemShape(index, 2)
                        ) { Text(if (lyrics) "song.section.lyrics".loc() else "song.section.play".loc()) }
                    }
                }
            }

            if (lyricsTab) {
                lyricsItems(model, snapshot, track, spotify.isConnected, listState)
            } else {
                when (model.phase) {
                    SongModel.Phase.LOADING -> item { AnalyzingCard() }
                    SongModel.Phase.UNAVAILABLE -> item { StatusCard(Icons.Rounded.MusicOff, "song.unavailable.title".loc(), "song.unavailable.body".loc()) }
                    SongModel.Phase.FAILED -> item {
                        StatusCard(Icons.Rounded.Error, "song.failed.title".loc(), "song.failed.body".loc(), "common.retry".loc()) {
                            scope.launch { model.reload(context.cacheDir) }
                        }
                    }
                    SongModel.Phase.READY -> {
                        val analysis = model.analysis
                        val option = model.selectedOption
                        if (analysis != null && option != null) {
                            readyItems(model, analysis, option, preview, onChord = { selectedChord = it }, onTempo = {
                                settings.metronomeTempo = analysis.tempo
                                settings.selectedTab = AppTab.METRONOME
                            }, onTune = {
                                settings.tunerTuningId = option.tuning.id
                                settings.selectedTab = AppTab.TUNER
                            })
                        }
                    }
                }
            }
        }
    }

    selectedChord?.let { chord ->
        ModalBottomSheet(onDismissRequest = { selectedChord = null }) {
            ChordDetail(chord, model.analysis?.let { analysis -> model.selectedOption?.let { flats(analysis, it) } })
        }
    }
}

private fun flats(analysis: SongAnalysis, option: PlayingOption): Boolean =
    if (option.kind == OptionKind.POWER_CHORDS) analysis.key.prefersFlats else analysis.key.transposed(option.shapeOffset).prefersFlats

@Composable
private fun Header(
    track: Track,
    playingHere: Boolean,
    preview: PreviewPlayer,
    previewUrl: String?,
    message: String?,
    onPlay: () -> Unit
) {
    val haptics = rememberHaptics()
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Artwork(track.artworkUrl, Modifier.size(220.dp), 28.dp)
        Text(track.title, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
        Text(track.artist, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Button(onClick = onPlay, modifier = Modifier.weight(1f).height(48.dp)) {
                Icon(if (playingHere) Icons.Rounded.Pause else Icons.Rounded.PlayArrow, contentDescription = null)
                HorizontalSpace(6.dp)
                Text(if (playingHere) "song.pause".loc() else "song.playSpotify".loc(), maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            if (previewUrl != null) {
                FilledTonalButton(onClick = {
                    haptics.tap()
                    preview.toggle(previewUrl)
                }, modifier = Modifier.height(48.dp)) {
                    Icon(if (preview.isPlaying) Icons.Rounded.Pause else Icons.Rounded.GraphicEq, contentDescription = null)
                    HorizontalSpace(6.dp)
                    Text("song.preview".loc())
                }
            }
        }
        if (preview.loadedUrl != null) {
            LinearProgressIndicator(progress = { preview.progress }, modifier = Modifier.fillMaxWidth())
        }
        if (message != null) {
            Text(message, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
        }
    }
}

@Composable
private fun AnalyzingCard() {
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(
            Modifier
                .fillMaxWidth()
                .padding(28.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            CircularProgressIndicator()
            Text("song.analyzing.title".loc(), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            Text("song.analyzing.body".loc(), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
        }
    }
}

private fun androidx.compose.foundation.lazy.LazyListScope.readyItems(
    model: SongModel,
    analysis: SongAnalysis,
    option: PlayingOption,
    preview: PreviewPlayer,
    onChord: (Chord) -> Unit,
    onTempo: () -> Unit,
    onTune: () -> Unit
) {
    val preferFlats = flats(analysis, option)
    if (analysis.isVerified) {
        item {
            AssistChip(onClick = {}, label = { Text("song.verified".loc()) }, leadingIcon = { Icon(Icons.Rounded.Verified, contentDescription = null, modifier = Modifier.size(18.dp)) })
        }
    }
    item {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                InfoTile("song.fact.key".loc(), analysis.key.name, Icons.Rounded.Key, Modifier.weight(1f))
                InfoTile(
                    "song.fact.tempo".loc(),
                    if (analysis.tempo > 0) "${analysis.tempo.toInt()} BPM" else "—",
                    Icons.Rounded.Speed,
                    Modifier.weight(1f),
                    if (analysis.tempo > 0) onTempo else null
                )
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                InfoTile("song.fact.capo".loc(), if (option.capo > 0) "song.capo.fret".locf(option.capo) else "song.capo.none".loc(), Icons.Rounded.Straighten, Modifier.weight(1f))
                InfoTile("song.fact.tuning".loc(), option.tuning.name, Icons.Rounded.Tune, Modifier.weight(1f), onTune)
            }
        }
    }
    item {
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            SectionHeader("song.ways.title".loc(), "song.ways.subtitle".loc())
            LazyRow(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                items(model.options, key = { it.id }) { candidate ->
                    WayCard(candidate, candidate.id == option.id, flats(analysis, candidate)) {
                        model.selectedOptionId = candidate.id
                    }
                }
            }
        }
    }
    item { TuningCard(option, onTune) }
    if (option.capo > 0) {
        item {
            ElevatedCard(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    SectionHeader("song.capo.title".loc(), "song.capo.subtitle".locf(option.capo))
                    Fretboard(option.tuning.notes, emptySet(), null, fretCount = maxOf(7, option.capo + 2), capo = option.capo)
                }
            }
        }
    }
    item {
        val active = activeSegment(analysis, preview)?.let { option.shape(it.chord) }
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            SectionHeader("song.chords.title".loc(), "song.chords.subtitle".loc())
            option.shapes.chunked(3).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    row.forEach { chord ->
                        val sounding = if (option.kind == OptionKind.POWER_CHORDS || option.shapeOffset == 0) null
                        else chord.transposed(-option.shapeOffset).name(analysis.key.prefersFlats)
                        ChordCard(chord, preferFlats, chord == active, sounding, { onChord(chord) }, Modifier.weight(1f))
                    }
                    repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
                }
            }
        }
    }
    if (analysis.isVerified) {
        item {
            ElevatedCard(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
                    SectionHeader("song.sheet.title".loc(), "song.sheet.subtitle".loc())
                    analysis.sections.forEach { section ->
                        Text("sheet.${section.name}".loc().uppercase(), style = MaterialTheme.typography.labelMedium, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            section.chords.forEach { chord ->
                                val shape = option.shape(chord)
                                FilterChip(selected = false, onClick = { onChord(shape) }, label = { Text(shape.name(preferFlats), fontWeight = FontWeight.Bold) })
                            }
                        }
                    }
                }
            }
        }
    }
    if (analysis.segments.isNotEmpty()) {
        item {
            val active = activeSegment(analysis, preview)
            val url = model.previewUrl
            ElevatedCard(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    SectionHeader("song.progression.title".loc(), "song.progression.subtitle".loc())
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        analysis.segments.forEach { segment ->
                            FilterChip(
                                selected = segment == active,
                                onClick = { if (url != null) preview.play(url, segment.start) },
                                label = { Text(option.shape(segment.chord).name(preferFlats), fontWeight = FontWeight.Bold) }
                            )
                        }
                    }
                }
            }
        }
    }
    item {
        val patterns = StrumPattern.recommended(analysis.tempo, option.kind == OptionKind.POWER_CHORDS)
        val index = model.strumIndex.coerceIn(0, patterns.size - 1)
        ElevatedCard(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
                SectionHeader("song.strum.title".loc(), patterns[index].title)
                StrumPatternRow(patterns[index])
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    patterns.forEachIndexed { position, pattern ->
                        RiffChip(pattern.title, position == index) { model.strumIndex = position }
                    }
                }
            }
        }
    }
    item {
        val scale = if (analysis.key.isMinor) ScaleType.MINOR_PENTATONIC else ScaleType.MAJOR_PENTATONIC
        ElevatedCard(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                SectionHeader("song.scale.title".loc(), "${analysis.key.name} · ${scale.title}")
                Fretboard(option.tuning.notes, scale.pitchClasses(analysis.key.tonic), analysis.key.tonic, capo = option.capo, preferFlats = analysis.key.prefersFlats)
            }
        }
    }
    item {
        Text(
            (if (analysis.isVerified) "song.disclaimer.verified" else "song.disclaimer").loc(),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp)
        )
    }
}

private fun activeSegment(analysis: SongAnalysis, preview: PreviewPlayer): ChordSegment? {
    if (preview.loadedUrl == null || preview.position <= 0) return null
    val time = preview.position
    return analysis.segments.firstOrNull { time >= it.start && time < it.end }
}

@Composable
private fun WayCard(option: PlayingOption, selected: Boolean, preferFlats: Boolean, onClick: () -> Unit) {
    Card(
        onClick = onClick,
        modifier = Modifier.width(232.dp),
        border = BorderStroke(if (selected) 2.dp else 1.dp, if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow)
    ) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(option.title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            Text(option.setupSummary, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
            Text(option.shapes.take(6).joinToString(" · ") { it.name(preferFlats) }, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            LinearProgressIndicator(progress = { option.levelValue }, modifier = Modifier.fillMaxWidth())
            Text(option.level, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

@Composable
private fun TuningCard(option: PlayingOption, onTune: () -> Unit) {
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            SectionHeader("song.tuning.title".loc(), option.tuning.name) {
                FilledTonalButton(onClick = onTune) {
                    Icon(Icons.Rounded.Tune, contentDescription = null, modifier = Modifier.size(18.dp))
                    HorizontalSpace(6.dp)
                    Text("song.tuning.open".loc())
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                (0 until 6).forEach { string ->
                    val changed = option.tuning.notes[string] != Tuning.STANDARD.notes[string]
                    Column(
                        Modifier
                            .weight(1f)
                            .background(
                                if (changed) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainerHighest,
                                RoundedCornerShape(12.dp)
                            )
                            .padding(vertical = 10.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(option.tuning.noteName(string), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                        Text("${6 - string}", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
            }
            if (option.tuning.id != Tuning.STANDARD.id) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Info, contentDescription = null, modifier = Modifier.size(18.dp), tint = MaterialTheme.colorScheme.onSurfaceVariant)
                    Text("tuning.${option.tuning.id}.hint".loc(), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        }
    }
}

@Composable
fun ChordDetail(chord: Chord, preferFlats: Boolean?) {
    val settings = app().settings
    val haptics = rememberHaptics()
    var index by remember(chord) { mutableIntStateOf(0) }
    Column(
        Modifier
            .fillMaxWidth()
            .padding(start = 24.dp, end = 24.dp, bottom = 32.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Text(chord.name(preferFlats), style = MaterialTheme.typography.displaySmall, fontWeight = FontWeight.ExtraBold)
        Text(chord.pitchClasses.joinToString(" · ") { Notation.name(it, preferFlats) }, style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        VoicingPager(chord, index, { index = it })
        Button(onClick = {
            haptics.tap()
            val voicings = ChordLibrary.voicings(chord)
            if (voicings.isNotEmpty()) {
                SoundBoard.strum(voicings[index.coerceIn(0, voicings.size - 1)].midiNotes(Tuning.STANDARD.notes), settings.referencePitch)
            }
        }, modifier = Modifier.fillMaxWidth()) {
            Icon(Icons.AutoMirrored.Rounded.VolumeUp, contentDescription = null)
            HorizontalSpace(8.dp)
            Text("chords.play".loc())
        }
    }
}

private fun androidx.compose.foundation.lazy.LazyListScope.lyricsItems(
    model: SongModel,
    snapshot: PlaybackSnapshot?,
    track: Track,
    connected: Boolean,
    listState: androidx.compose.foundation.lazy.LazyListState
) {
    when (model.lyricsPhase) {
        SongModel.LyricsPhase.LOADING -> item {
            Box(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 40.dp),
                contentAlignment = Alignment.Center
            ) { CircularProgressIndicator() }
        }
        SongModel.LyricsPhase.MISSING -> item { StatusCard(Icons.Rounded.Lyrics, "lyrics.missing.title".loc(), "lyrics.missing.body".loc()) }
        SongModel.LyricsPhase.READY -> {
            val lyrics = model.lyrics ?: return
            if (lyrics.isInstrumental) {
                item { StatusCard(Icons.Rounded.Piano, "lyrics.instrumental.title".loc(), "lyrics.instrumental.body".loc()) }
                return
            }
            val following = lyrics.isSynced && snapshot.matches(track)
            item {
                val text = when {
                    !lyrics.isSynced -> "lyrics.unsynced".loc()
                    following -> "lyrics.following".loc()
                    connected -> "lyrics.playToSync".loc()
                    else -> "lyrics.connectToSync".loc()
                }
                AssistChip(onClick = {}, label = { Text(text) }, leadingIcon = { Icon(if (following) Icons.Rounded.GraphicEq else Icons.Rounded.Lyrics, contentDescription = null, modifier = Modifier.size(18.dp)) })
            }
            item {
                LyricsBody(lyrics.lines, if (following) snapshot else null, listState)
            }
            item {
                Text("lyrics.credit".loc(), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
    }
}

@Composable
private fun LyricsBody(lines: List<LyricLine>, snapshot: PlaybackSnapshot?, listState: androidx.compose.foundation.lazy.LazyListState) {
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(snapshot != null) {
        while (snapshot != null) {
            now = System.currentTimeMillis()
            delay(250)
        }
    }
    val position = snapshot?.let { if (it.isPlaying) it.progress + (now - it.fetchedAt) / 1000.0 else it.progress }
    val active = if (position == null) null else lines.lastOrNull { line -> line.time != null && line.time <= position + 0.25 }?.id
    val offsets = remember(lines) { HashMap<Int, Float>() }
    LaunchedEffect(active) {
        val target = active ?: return@LaunchedEffect
        val offset = offsets[target] ?: return@LaunchedEffect
        listState.animateScrollToItem(3, (offset - 240f).toInt().coerceAtLeast(0))
    }
    Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
        lines.forEach { line ->
            val color = when {
                active == null -> MaterialTheme.colorScheme.onSurface
                line.id == active -> MaterialTheme.colorScheme.primary
                line.id < active -> MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f)
                else -> MaterialTheme.colorScheme.onSurface.copy(alpha = 0.85f)
            }
            Text(
                line.text.ifEmpty { "♪" },
                style = MaterialTheme.typography.titleLarge,
                fontWeight = if (line.id == active) FontWeight.ExtraBold else FontWeight.Bold,
                color = color,
                modifier = Modifier.onGloballyPositioned { offsets[line.id] = it.positionInParent().y }
            )
        }
    }
}
