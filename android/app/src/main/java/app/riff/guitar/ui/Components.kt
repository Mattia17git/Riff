@file:OptIn(ExperimentalMaterial3Api::class)

package app.riff.guitar.ui

import android.os.Build
import android.view.HapticFeedbackConstants
import android.view.View
import androidx.compose.animation.AnimatedContent
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.ArrowUpward
import androidx.compose.material.icons.rounded.MusicNote
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import app.riff.guitar.AppContainer
import app.riff.guitar.RiffApplication
import app.riff.guitar.core.loc
import app.riff.guitar.core.locf
import app.riff.guitar.music.Chord
import app.riff.guitar.music.ChordLibrary
import app.riff.guitar.music.ChordVoicing
import app.riff.guitar.music.Notation
import app.riff.guitar.music.Stroke as StrumStroke
import app.riff.guitar.music.StrumPattern
import coil.compose.AsyncImage
import kotlin.math.max
import kotlin.math.min

@Composable
fun app(): AppContainer = (LocalContext.current.applicationContext as RiffApplication).container

class Haptics(private val view: View, private val enabled: () -> Boolean) {
    fun tap() {
        if (enabled()) view.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
    }

    fun tick() {
        if (enabled()) view.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
    }

    fun success() {
        if (!enabled()) return
        val effect = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.LONG_PRESS
        view.performHapticFeedback(effect)
    }
}

@Composable
fun rememberHaptics(): Haptics {
    val view = LocalView.current
    val settings = app().settings
    return remember(view) { Haptics(view) { settings.haptics } }
}

@Composable
fun ScreenScaffold(
    title: String,
    large: Boolean = true,
    onBack: (() -> Unit)? = null,
    actions: @Composable RowScope.() -> Unit = {},
    content: @Composable (PaddingValues) -> Unit
) {
    val behavior = if (large) TopAppBarDefaults.exitUntilCollapsedScrollBehavior() else TopAppBarDefaults.pinnedScrollBehavior()
    val colors = TopAppBarDefaults.topAppBarColors(
        containerColor = MaterialTheme.colorScheme.background,
        scrolledContainerColor = MaterialTheme.colorScheme.surfaceContainer
    )
    val navigation: @Composable () -> Unit = {
        if (onBack != null) {
            IconButton(onClick = onBack) {
                Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = null)
            }
        }
    }
    Scaffold(
        modifier = Modifier.nestedScroll(behavior.nestedScrollConnection),
        containerColor = MaterialTheme.colorScheme.background,
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        topBar = {
            if (large) {
                LargeTopAppBar(
                    title = { Text(title, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis) },
                    navigationIcon = navigation,
                    actions = actions,
                    colors = colors,
                    scrollBehavior = behavior
                )
            } else {
                TopAppBar(
                    title = { Text(title, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis) },
                    navigationIcon = navigation,
                    actions = actions,
                    colors = colors,
                    scrollBehavior = behavior
                )
            }
        },
        content = content
    )
}

fun pickPath(size: Size): Path {
    val sx = size.width / 88f
    val sy = size.height / 88f
    fun x(value: Float) = (value - 6) * sx
    fun y(value: Float) = (value - 6) * sy
    return Path().apply {
        moveTo(x(50f), y(6f))
        cubicTo(x(80f), y(6f), x(94f), y(18f), x(94f), y(36f))
        cubicTo(x(94f), y(56f), x(70f), y(82f), x(56f), y(92f))
        quadraticBezierTo(x(50f), y(96f), x(44f), y(92f))
        cubicTo(x(30f), y(82f), x(6f), y(56f), x(6f), y(36f))
        cubicTo(x(6f), y(18f), x(20f), y(6f), x(50f), y(6f))
        close()
    }
}

@Composable
fun RiffLogo(size: Dp, modifier: Modifier = Modifier) {
    val pick = MaterialTheme.colorScheme.onBackground
    val bars = MaterialTheme.colorScheme.background
    Canvas(modifier.size(size)) {
        drawPath(pickPath(this.size), pick)
        val scale = this.size.width / 88f
        val heights = listOf(15f, 27f, 40f, 27f, 15f)
        heights.forEachIndexed { index, height ->
            val centerX = (28f + index * 11f - 6f) * scale
            val half = (height - 6.4f) / 2f
            drawLine(
                bars,
                Offset(centerX, (45f - half - 6f) * scale),
                Offset(centerX, (45f + half - 6f) * scale),
                strokeWidth = 6.4f * scale,
                cap = StrokeCap.Round
            )
        }
    }
}

@Composable
fun Artwork(url: String?, modifier: Modifier = Modifier, corner: Dp = 16.dp) {
    Box(
        modifier
            .clip(RoundedCornerShape(corner))
            .background(MaterialTheme.colorScheme.surfaceContainerHigh),
        contentAlignment = Alignment.Center
    ) {
        Icon(Icons.Rounded.MusicNote, contentDescription = null, tint = MaterialTheme.colorScheme.onSurfaceVariant)
        if (url != null) {
            AsyncImage(model = url, contentDescription = null, contentScale = ContentScale.Crop, modifier = Modifier.fillMaxSize())
        }
    }
}

@Composable
fun SectionHeader(title: String, subtitle: String? = null, modifier: Modifier = Modifier, trailing: @Composable (() -> Unit)? = null) {
    Row(modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(title, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
            if (subtitle != null) {
                Text(subtitle, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
        trailing?.invoke()
    }
}

@Composable
fun RiffChip(title: String, selected: Boolean, onClick: () -> Unit) {
    FilterChip(selected = selected, onClick = onClick, label = { Text(title, maxLines = 1) })
}

@Composable
fun InfoTile(title: String, value: String, icon: ImageVector, modifier: Modifier = Modifier, onClick: (() -> Unit)? = null) {
    val content: @Composable () -> Unit = {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
            Text(value, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(title, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
        }
    }
    if (onClick != null) {
        ElevatedCard(onClick = onClick, modifier = modifier) { content() }
    } else {
        ElevatedCard(modifier = modifier) { content() }
    }
}

@Composable
fun StatusCard(icon: ImageVector, title: String, message: String, actionTitle: String? = null, onAction: (() -> Unit)? = null) {
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(
            Modifier
                .fillMaxWidth()
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(36.dp), tint = MaterialTheme.colorScheme.primary)
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
            Text(message, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
            if (actionTitle != null && onAction != null) {
                FilledTonalButton(onClick = onAction) { Text(actionTitle) }
            }
        }
    }
}

private fun DrawScope.label(measurer: TextMeasurer, text: String, center: Offset, sizePx: Float, color: Color, weight: FontWeight = FontWeight.Bold) {
    val layout = measurer.measure(AnnotatedString(text), TextStyle(color = color, fontSize = sizePx.toSp(), fontWeight = weight))
    drawText(layout, topLeft = Offset(center.x - layout.size.width / 2f, center.y - layout.size.height / 2f))
}

@Composable
fun ChordDiagram(voicing: ChordVoicing, modifier: Modifier = Modifier, showFingers: Boolean = true) {
    val measurer = rememberTextMeasurer()
    val ink = MaterialTheme.colorScheme.onSurface
    val dot = MaterialTheme.colorScheme.primary
    val onDot = MaterialTheme.colorScheme.onPrimary
    val leftHanded = app().settings.leftHanded
    Canvas(modifier) {
        val fretCount = 5
        val base = voicing.baseFret
        val left = size.width * (if (base > 1) 0.17f else 0.09f)
        val right = size.width * 0.09f
        val top = size.height * 0.15f
        val bottom = size.height * 0.04f
        val width = size.width - left - right
        val height = size.height - top - bottom
        val stringGap = width / 5
        val fretGap = height / fretCount
        val radius = min(stringGap, fretGap) * 0.38f

        fun x(string: Int) = left + (if (leftHanded) 5 - string else string) * stringGap
        fun y(row: Int) = top + (row + 0.5f) * fretGap

        for (fret in 0..fretCount) {
            val position = top + fret * fretGap
            drawLine(ink.copy(alpha = 0.28f), Offset(left, position), Offset(left + width, position), strokeWidth = 1.dp.toPx())
        }
        if (base == 1) {
            drawRoundRect(ink.copy(alpha = 0.85f), topLeft = Offset(left - 1, top - 3.dp.toPx()), size = Size(width + 2, 4.5.dp.toPx()), cornerRadius = CornerRadius(2f))
        } else {
            label(measurer, "${base}fr", Offset(left * 0.45f, y(0)), max(radius * 0.95f, 9.dp.toPx()), ink.copy(alpha = 0.55f), FontWeight.SemiBold)
        }
        for (string in 0 until 6) {
            drawLine(ink.copy(alpha = 0.5f), Offset(x(string), top), Offset(x(string), top + height), strokeWidth = (0.8f + (5 - string) * 0.22f).dp.toPx())
        }
        val markerY = top - max(radius * 1.25f, 9.dp.toPx())
        val markerSize = max(radius * 1.1f, 7.dp.toPx())
        for (string in 0 until 6) {
            val fret = voicing.frets[string]
            if (fret < 0) {
                label(measurer, "×", Offset(x(string), markerY), markerSize * 1.25f, ink.copy(alpha = 0.5f), FontWeight.SemiBold)
            } else if (fret == 0) {
                drawCircle(ink.copy(alpha = 0.6f), radius = markerSize / 2, center = Offset(x(string), markerY), style = Stroke(1.4.dp.toPx()))
            }
        }
        val barre = voicing.barre
        if (barre != null && barre.fret >= base) {
            val row = barre.fret - base
            val first = min(x(barre.fromString), x(barre.toString))
            val last = max(x(barre.fromString), x(barre.toString))
            drawRoundRect(dot, topLeft = Offset(first - radius, y(row) - radius), size = Size(last - first + radius * 2, radius * 2), cornerRadius = CornerRadius(radius))
            if (showFingers) label(measurer, "1", Offset((first + last) / 2, y(row)), radius * 1.15f, onDot)
        }
        for (string in 0 until 6) {
            val fret = voicing.frets[string]
            if (fret <= 0) continue
            if (barre != null && fret == barre.fret && string in barre.fromString..barre.toString) continue
            val row = fret - base
            if (row < 0 || row >= fretCount) continue
            val center = Offset(x(string), y(row))
            drawCircle(dot, radius, center)
            val finger = voicing.fingers[string]
            if (showFingers && finger > 0) label(measurer, "$finger", center, radius * 1.15f, onDot)
        }
    }
}

@Composable
fun ChordCard(chord: Chord, preferFlats: Boolean?, highlighted: Boolean, soundingName: String?, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val voicing = remember(chord) { ChordLibrary.voicings(chord).firstOrNull() }
    OutlinedCard(
        onClick = onClick,
        modifier = modifier,
        colors = CardDefaults.outlinedCardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
        border = BorderStroke(
            if (highlighted) 2.dp else 1.dp,
            if (highlighted) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant
        )
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .padding(vertical = 12.dp, horizontal = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Text(chord.name(preferFlats), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, maxLines = 1)
            if (soundingName != null) {
                Text("song.chords.soundsAs".locf(soundingName), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
            }
            if (voicing != null) {
                ChordDiagram(voicing, Modifier.size(74.dp, 86.dp), showFingers = false)
            }
        }
    }
}

@Composable
fun Fretboard(
    tuning: List<Int>,
    highlighted: Set<Int>,
    root: Int?,
    modifier: Modifier = Modifier,
    fretCount: Int = 15,
    capo: Int = 0,
    showIntervals: Boolean = false,
    preferFlats: Boolean? = null
) {
    val measurer = rememberTextMeasurer()
    val ink = MaterialTheme.colorScheme.onSurface
    val accent = MaterialTheme.colorScheme.primary
    val onAccent = MaterialTheme.colorScheme.onPrimary
    val soft = MaterialTheme.colorScheme.secondaryContainer
    val onSoft = MaterialTheme.colorScheme.onSecondaryContainer
    val leftHanded = app().settings.leftHanded
    val fretWidth = 54.dp
    val openWidth = 42.dp
    val stringGap = 26.dp
    val topInset = 14.dp
    val scroll = rememberScrollState()
    LaunchedEffect(leftHanded, scroll.maxValue) {
        if (leftHanded) scroll.scrollTo(scroll.maxValue) else scroll.scrollTo(0)
    }
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Box(modifier.horizontalScroll(scroll)) {
            Canvas(Modifier.size(openWidth + fretWidth * fretCount + 14.dp, topInset + stringGap * 5 + 40.dp)) {
                val fw = fretWidth.toPx()
                val ow = openWidth.toPx()
                val gap = stringGap.toPx()
                val top = topInset.toPx()
                val bottom = top + gap * 5

                fun mirror(value: Float) = if (leftHanded) size.width - value else value
                fun fretLine(fret: Int) = ow + fret * fw
                fun noteX(fret: Int) = if (fret == 0) ow / 2 else ow + (fret - 0.5f) * fw
                fun stringY(string: Int) = top + (5 - string) * gap

                val boardLeft = min(mirror(ow), mirror(fretLine(fretCount)))
                drawRoundRect(ink.copy(alpha = 0.05f), topLeft = Offset(boardLeft, top - 6.dp.toPx()), size = Size(fretCount * fw, gap * 5 + 12.dp.toPx()), cornerRadius = CornerRadius(6.dp.toPx()))

                val dotRadius = 5.dp.toPx()
                for (marker in listOf(3, 5, 7, 9, 15, 17, 19, 21)) {
                    if (marker <= fretCount) drawCircle(ink.copy(alpha = 0.12f), dotRadius, Offset(mirror(noteX(marker)), (top + bottom) / 2))
                }
                if (fretCount >= 12) {
                    drawCircle(ink.copy(alpha = 0.12f), dotRadius, Offset(mirror(noteX(12)), (top + bottom) / 2 - gap))
                    drawCircle(ink.copy(alpha = 0.12f), dotRadius, Offset(mirror(noteX(12)), (top + bottom) / 2 + gap))
                }
                for (fret in 0..fretCount) {
                    val x = mirror(fretLine(fret))
                    drawLine(ink.copy(alpha = if (fret == 0) 0.8f else 0.22f), Offset(x, top - 6.dp.toPx()), Offset(x, bottom + 6.dp.toPx()), strokeWidth = if (fret == 0) 4.dp.toPx() else 1.2.dp.toPx())
                }
                for (string in 0 until 6) {
                    drawLine(ink.copy(alpha = 0.45f), Offset(mirror(fretLine(0)), stringY(string)), Offset(mirror(fretLine(fretCount)), stringY(string)), strokeWidth = (0.8f + (5 - string) * 0.3f).dp.toPx())
                }
                for (fret in listOf(1, 3, 5, 7, 9, 12, 15, 17, 19, 21)) {
                    if (fret <= fretCount) label(measurer, "$fret", Offset(mirror(noteX(fret)), bottom + 22.dp.toPx()), 11.dp.toPx(), ink.copy(alpha = 0.45f), FontWeight.SemiBold)
                }
                if (capo in 1..fretCount) {
                    val x = mirror(fretLine(capo) - fw * 0.3f)
                    drawRoundRect(ink.copy(alpha = 0.75f), topLeft = Offset(x - 6.dp.toPx(), top - 10.dp.toPx()), size = Size(12.dp.toPx(), bottom - top + 20.dp.toPx()), cornerRadius = CornerRadius(6.dp.toPx()))
                }
                val noteRadius = 11.5.dp.toPx()
                for (string in 0 until min(6, tuning.size)) {
                    for (fret in 0..fretCount) {
                        if (capo > 0 && fret < capo) continue
                        val pitchClass = Notation.pitchClass(tuning[string] + fret)
                        if (pitchClass !in highlighted) continue
                        val isRoot = pitchClass == root
                        val center = Offset(mirror(noteX(fret)), stringY(string))
                        drawCircle(if (isRoot) accent else soft, noteRadius, center)
                        val text = if (showIntervals && root != null) Notation.intervalName(pitchClass - root) else Notation.name(pitchClass, preferFlats)
                        label(measurer, text, center, if (text.length > 2) 8.5.dp.toPx() else 10.dp.toPx(), if (isRoot) onAccent else onSoft)
                    }
                }
            }
        }
    }
}

@Composable
fun StrumPatternRow(pattern: StrumPattern) {
    val counts = listOf("1", "&", "2", "&", "3", "&", "4", "&")
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Row(Modifier.fillMaxWidth()) {
            pattern.strokes.forEachIndexed { index, stroke ->
                Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                    Box(Modifier.height(32.dp), contentAlignment = Alignment.Center) {
                        when (stroke) {
                            StrumStroke.DOWN -> Icon(Icons.Rounded.ArrowDownward, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(28.dp))
                            StrumStroke.UP -> Icon(Icons.Rounded.ArrowUpward, contentDescription = null, tint = MaterialTheme.colorScheme.onSurfaceVariant, modifier = Modifier.size(28.dp))
                            StrumStroke.REST -> Box(
                                Modifier
                                    .size(6.dp)
                                    .background(MaterialTheme.colorScheme.outline, CircleShape)
                            )
                        }
                    }
                    Text(
                        counts[index % counts.size],
                        style = MaterialTheme.typography.labelMedium,
                        color = if (index % 2 == 0) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

@Composable
fun VoicingPager(chord: Chord, index: Int, onIndexChange: (Int) -> Unit, width: Dp = 180.dp, height: Dp = 220.dp) {
    val voicings = remember(chord) { ChordLibrary.voicings(chord) }
    val current = if (voicings.isEmpty()) 0 else index.coerceIn(0, voicings.size - 1)
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        if (voicings.isEmpty()) {
            Text("—", style = MaterialTheme.typography.headlineLarge)
            return@Column
        }
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(onClick = { onIndexChange(max(0, current - 1)) }, enabled = current > 0) {
                    Icon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, contentDescription = null)
                }
                AnimatedContent(targetState = voicings[current], label = "voicing") { voicing ->
                    ChordDiagram(voicing, Modifier.size(width, height))
                }
                IconButton(onClick = { onIndexChange(min(voicings.size - 1, current + 1)) }, enabled = current < voicings.size - 1) {
                    Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, contentDescription = null)
                }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            voicings.indices.forEach { position ->
                Box(
                    Modifier
                        .size(width = if (position == current) 18.dp else 7.dp, height = 7.dp)
                        .background(
                            if (position == current) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                            CircleShape
                        )
                )
            }
        }
        val voicing = voicings[current]
        Text(
            if (voicing.baseFret == 1) "chords.position.open".loc() else "chords.position.fret".locf(voicing.baseFret),
            style = MaterialTheme.typography.labelMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

@Composable
fun VerticalSpace(height: Dp) {
    Spacer(Modifier.height(height))
}

@Composable
fun HorizontalSpace(width: Dp) {
    Spacer(Modifier.width(width))
}
