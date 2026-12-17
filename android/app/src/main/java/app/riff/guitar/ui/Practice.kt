@file:OptIn(ExperimentalMaterial3Api::class)

package app.riff.guitar.ui

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.VolumeUp
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Remove
import androidx.compose.material.icons.rounded.Stop
import androidx.compose.material.icons.rounded.TouchApp
import androidx.compose.material3.Button
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.scale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.riff.guitar.audio.MetronomeEngine
import app.riff.guitar.audio.SoundBoard
import app.riff.guitar.core.loc
import app.riff.guitar.music.Chord
import app.riff.guitar.music.ChordLibrary
import app.riff.guitar.music.ChordQuality
import app.riff.guitar.music.Notation
import app.riff.guitar.music.ScaleType
import app.riff.guitar.music.Tuning

class MetronomeModel {
    var isPlaying by mutableStateOf(false)
    var beatsPerBar by mutableIntStateOf(4)
    var currentBeat by mutableIntStateOf(-1)
    var onBeat: (Int) -> Unit = {}
    private val taps = mutableListOf<Long>()
    private val engine = MetronomeEngine { beat ->
        currentBeat = beat
        onBeat(beat)
    }

    fun toggle(tempo: Double) {
        if (isPlaying) stop() else start(tempo)
    }

    fun start(tempo: Double) {
        engine.tempo = tempo
        engine.beatsPerBar = beatsPerBar
        engine.start()
        isPlaying = true
    }

    fun stop() {
        engine.stop()
        isPlaying = false
        currentBeat = -1
    }

    fun update(tempo: Double) {
        engine.tempo = tempo
        engine.beatsPerBar = beatsPerBar
    }

    fun tap(): Double? {
        val now = System.currentTimeMillis()
        taps.removeAll { now - it > 2500 }
        taps.add(now)
        if (taps.size < 2) return null
        val average = taps.zipWithNext { a, b -> b - a }.average()
        if (average <= 0) return null
        return (60000 / average).coerceIn(40.0, 240.0).let { Math.round(it).toDouble() }
    }
}

@Composable
fun MetronomeScreen() {
    val container = app()
    val settings = container.settings
    val haptics = rememberHaptics()
    val model = container.metronome
    model.onBeat = { beat -> if (beat == 0) haptics.tap() else haptics.tick() }
    val signatures = listOf(2, 3, 4, 6)
    val tempo = settings.metronomeTempo

    fun setTempo(value: Double) {
        settings.metronomeTempo = value.coerceIn(40.0, 240.0)
        model.update(settings.metronomeTempo)
    }

    val marking = when {
        tempo < 60 -> "Largo"
        tempo < 76 -> "Adagio"
        tempo < 108 -> "Andante"
        tempo < 120 -> "Moderato"
        tempo < 156 -> "Allegro"
        tempo < 176 -> "Vivace"
        else -> "Presto"
    }

    ScreenScaffold("tab.metronome".loc()) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = padding.calculateTopPadding(), start = 24.dp, end = 24.dp, bottom = 24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(28.dp)
        ) {
            Row(Modifier.height(48.dp), horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
                repeat(model.beatsPerBar) { beat ->
                    val current = beat == model.currentBeat
                    val scale by animateFloatAsState(if (current) 1.25f else 1f, label = "beat")
                    Box(
                        Modifier
                            .size(if (beat == 0) 30.dp else 22.dp)
                            .scale(scale)
                            .background(if (current) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceContainerHighest, CircleShape)
                    )
                }
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text("${tempo.toInt()}", fontSize = 104.sp, fontWeight = FontWeight.ExtraBold)
                Text("BPM · $marking", style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            ElevatedCard(Modifier.fillMaxWidth()) {
                Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    FilledTonalIconButton(onClick = {
                        haptics.tick()
                        setTempo(tempo - 1)
                    }) { Icon(Icons.Rounded.Remove, contentDescription = null) }
                    Slider(value = tempo.toFloat(), onValueChange = { setTempo(Math.round(it).toDouble()) }, valueRange = 40f..240f, modifier = Modifier.weight(1f))
                    FilledTonalIconButton(onClick = {
                        haptics.tick()
                        setTempo(tempo + 1)
                    }) { Icon(Icons.Rounded.Add, contentDescription = null) }
                }
            }
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                signatures.forEachIndexed { index, beats ->
                    SegmentedButton(
                        selected = model.beatsPerBar == beats,
                        onClick = {
                            model.beatsPerBar = beats
                            model.update(tempo)
                        },
                        shape = SegmentedButtonDefaults.itemShape(index, signatures.size)
                    ) { Text(if (beats == 6) "6/8" else "$beats/4") }
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(24.dp), verticalAlignment = Alignment.CenterVertically) {
                FilledTonalButton(onClick = {
                    haptics.tap()
                    model.tap()?.let { setTempo(it) }
                }, modifier = Modifier.size(88.dp), shape = CircleShape, contentPadding = PaddingValues(0.dp)) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(Icons.Rounded.TouchApp, contentDescription = null)
                        Text("metronome.tap".loc(), style = MaterialTheme.typography.labelMedium)
                    }
                }
                FilledIconButton(
                    onClick = {
                        haptics.tap()
                        model.toggle(tempo)
                    },
                    modifier = Modifier.size(112.dp),
                    colors = IconButtonDefaults.filledIconButtonColors()
                ) {
                    Icon(
                        if (model.isPlaying) Icons.Rounded.Stop else Icons.Rounded.PlayArrow,
                        contentDescription = if (model.isPlaying) "metronome.stop".loc() else "metronome.start".loc(),
                        modifier = Modifier.size(48.dp)
                    )
                }
            }
        }
    }
}

@Composable
fun ChordsScreen() {
    val settings = app().settings
    val haptics = rememberHaptics()
    var scalesMode by remember { mutableStateOf(false) }
    var root by remember { mutableIntStateOf(0) }
    var quality by remember { mutableStateOf(ChordQuality.MAJOR) }
    var scale by remember { mutableStateOf(ScaleType.MINOR_PENTATONIC) }
    var voicingIndex by remember { mutableIntStateOf(0) }
    var intervals by remember { mutableStateOf(false) }
    val chord = Chord(root, quality)

    ScreenScaffold("tab.chords".loc()) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = padding.calculateTopPadding(), bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(18.dp)
        ) {
            SingleChoiceSegmentedButtonRow(
                Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp)
            ) {
                listOf(false, true).forEachIndexed { index, scales ->
                    SegmentedButton(
                        selected = scalesMode == scales,
                        onClick = { scalesMode = scales },
                        shape = SegmentedButtonDefaults.itemShape(index, 2)
                    ) { Text(if (scales) "chords.mode.scales".loc() else "chords.mode.chords".loc()) }
                }
            }
            ChipRow((0 until 12).map { Notation.name(it) }, root) {
                root = it
                voicingIndex = 0
            }
            if (!scalesMode) {
                ChipRow(ChordQuality.entries.map { it.label }, quality.ordinal) {
                    quality = ChordQuality.entries[it]
                    voicingIndex = 0
                }
                ElevatedCard(
                    Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp)
                ) {
                    Column(
                        Modifier
                            .fillMaxWidth()
                            .padding(20.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        Text(chord.name(), style = MaterialTheme.typography.displaySmall, fontWeight = FontWeight.ExtraBold)
                        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                            quality.intervals.forEach { interval ->
                                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                    Text(Notation.name(root + interval), fontWeight = FontWeight.Bold)
                                    Text(Notation.intervalName(interval), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                }
                            }
                        }
                        VoicingPager(chord, voicingIndex, { voicingIndex = it }, 190.dp, 230.dp)
                        Button(onClick = {
                            haptics.tap()
                            val voicings = ChordLibrary.voicings(chord)
                            if (voicings.isNotEmpty()) {
                                SoundBoard.strum(voicings[voicingIndex.coerceIn(0, voicings.size - 1)].midiNotes(Tuning.STANDARD.notes), settings.referencePitch)
                            }
                        }, modifier = Modifier.fillMaxWidth()) {
                            Icon(Icons.AutoMirrored.Rounded.VolumeUp, contentDescription = null)
                            HorizontalSpace(8.dp)
                            Text("chords.play".loc())
                        }
                    }
                }
                FretboardCard("chords.fretboard.title".loc(), "chords.fretboard.subtitle".loc(), chord.pitchClasses.toSet(), root, intervals) { intervals = !intervals }
            } else {
                ChipRow(ScaleType.entries.map { it.title }, scale.ordinal) { scale = ScaleType.entries[it] }
                ElevatedCard(
                    Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp)
                ) {
                    Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Text("${Notation.name(root)} ${scale.title}", style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
                        Row(Modifier.fillMaxWidth()) {
                            scale.intervals.forEach { interval ->
                                Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                                    Text(Notation.name(root + interval), fontWeight = FontWeight.Bold)
                                    Text(Notation.intervalName(interval), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                }
                            }
                        }
                        FilledTonalButton(onClick = {
                            haptics.tap()
                            val base = 52 + Notation.pitchClass(root - 4)
                            SoundBoard.strum(scale.intervals.map { base + it } + (base + 12), settings.referencePitch, 0.28)
                        }, modifier = Modifier.fillMaxWidth()) {
                            Icon(Icons.Rounded.PlayArrow, contentDescription = null)
                            HorizontalSpace(8.dp)
                            Text("chords.playScale".loc())
                        }
                    }
                }
                FretboardCard("chords.fretboard.scaleTitle".loc(), "chords.fretboard.scaleSubtitle".loc(), scale.pitchClasses(root), root, intervals) { intervals = !intervals }
            }
        }
    }
}

@Composable
private fun ChipRow(titles: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    val haptics = rememberHaptics()
    Row(
        Modifier
            .horizontalScroll(rememberScrollState())
            .padding(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        titles.forEachIndexed { index, title ->
            RiffChip(title, index == selected) {
                haptics.tick()
                onSelect(index)
            }
        }
    }
}

@Composable
private fun FretboardCard(title: String, subtitle: String, highlighted: Set<Int>, root: Int, intervals: Boolean, onToggle: () -> Unit) {
    ElevatedCard(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
    ) {
        Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            SectionHeader(title, subtitle) {
                RiffChip("chords.intervals".loc(), intervals, onToggle)
            }
            Fretboard(Tuning.STANDARD.notes, highlighted, root, showIntervals = intervals)
        }
    }
}

