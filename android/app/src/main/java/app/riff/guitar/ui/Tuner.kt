@file:OptIn(ExperimentalMaterial3Api::class)

package app.riff.guitar.ui

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material.icons.rounded.MicOff
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Error
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.compose.runtime.CompositionLocalProvider
import app.riff.guitar.audio.PitchEstimate
import app.riff.guitar.audio.TunerEngine
import app.riff.guitar.core.loc
import app.riff.guitar.music.Pitch
import app.riff.guitar.music.Tuning
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

private val InTune = Color(0xFF34D399)

class TunerModel {
    var autoDetect by mutableStateOf(true)
    var selectedString by mutableIntStateOf(0)
    var activeString by mutableStateOf<Int?>(null)
    var cents by mutableDoubleStateOf(0.0)
    var frequency by mutableDoubleStateOf(0.0)
    var hasSignal by mutableStateOf(false)
    var failed by mutableStateOf(false)
    var tunedCount by mutableIntStateOf(0)
    val tunedStrings = mutableStateListOf<Int>()
    var tuning: Tuning = Tuning.STANDARD
    var reference: Double = 440.0

    private var smoothed: Double? = null
    private var lastTarget: Int? = null
    private var inTuneSince: Long? = null
    private var lastSignal = 0L
    private val engine = TunerEngine { handle(it) }

    val isInTune: Boolean get() = hasSignal && abs(cents) < 4
    val displayString: Int get() = activeString ?: selectedString

    fun start() {
        failed = !engine.start()
    }

    fun stop() {
        engine.stop()
        hasSignal = false
    }

    fun select(string: Int) {
        autoDetect = false
        selectedString = string
        activeString = string
        smoothed = null
        inTuneSince = null
        engine.playReference(Pitch.frequency(tuning.notes[string].toDouble(), reference))
    }

    fun reset() {
        tunedStrings.clear()
        activeString = null
        smoothed = null
    }

    private fun handle(estimate: PitchEstimate?) {
        val now = System.currentTimeMillis()
        if (estimate == null || estimate.clarity <= 0.75) {
            if (now - lastSignal > 900) {
                hasSignal = false
                inTuneSince = null
                smoothed = null
            }
            return
        }
        val target = if (autoDetect) nearest(estimate.frequency) else selectedString
        val raw = Pitch.cents(estimate.frequency, Pitch.frequency(tuning.notes[target].toDouble(), reference))
        if (abs(raw) >= 650) return
        lastSignal = now
        if (lastTarget != target) {
            smoothed = null
            inTuneSince = null
        }
        lastTarget = target
        val value = smoothed?.let { it * 0.65 + raw * 0.35 } ?: raw
        smoothed = value
        frequency = estimate.frequency
        cents = value
        activeString = target
        if (autoDetect) selectedString = target
        hasSignal = true
        if (abs(value) < 4) {
            val since = inTuneSince
            if (since == null) {
                inTuneSince = now
            } else if (now - since > 600 && target !in tunedStrings) {
                tunedStrings.add(target)
                tunedCount++
            }
        } else {
            inTuneSince = null
        }
    }

    private fun nearest(frequency: Double): Int =
        tuning.notes.indices.minByOrNull { abs(Pitch.cents(frequency, Pitch.frequency(tuning.notes[it].toDouble(), reference))) } ?: 0
}

@Composable
fun TunerScreen() {
    val container = app()
    val settings = container.settings
    val context = LocalContext.current
    val haptics = rememberHaptics()
    val model = remember { TunerModel() }
    var granted by remember {
        mutableStateOf(ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
    }
    var asked by remember { mutableStateOf(false) }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) {
        granted = it
        asked = true
    }
    var menu by remember { mutableStateOf(false) }

    model.tuning = settings.tunerTuning
    model.reference = settings.referencePitch

    LaunchedEffect(Unit) { if (!granted) launcher.launch(Manifest.permission.RECORD_AUDIO) }
    LaunchedEffect(settings.tunerTuningId) { model.reset() }
    LaunchedEffect(model.tunedCount) { if (model.tunedCount > 0) haptics.success() }

    if (granted) {
        LifecycleResumeEffect(Unit) {
            model.start()
            onPauseOrDispose { model.stop() }
        }
    }

    ScreenScaffold(
        title = "tab.tuner".loc(),
        actions = {
            Box {
                TextButton(onClick = { menu = true }) {
                    Text(settings.tunerTuning.name, fontWeight = FontWeight.SemiBold)
                    Icon(Icons.Rounded.KeyboardArrowDown, contentDescription = null)
                }
                DropdownMenu(expanded = menu, onDismissRequest = { menu = false }) {
                    Tuning.all.forEach { tuning ->
                        DropdownMenuItem(
                            text = {
                                Column {
                                    Text(tuning.name, fontWeight = FontWeight.SemiBold)
                                    Text(tuning.summary, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                }
                            },
                            onClick = {
                                menu = false
                                settings.tunerTuningId = tuning.id
                            },
                            trailingIcon = { if (tuning.id == settings.tunerTuningId) Icon(Icons.Rounded.Check, contentDescription = null) }
                        )
                    }
                }
            }
        }
    ) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = padding.calculateTopPadding(), start = 20.dp, end = 20.dp, bottom = 24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(22.dp)
        ) {
            when {
                !granted -> StatusCard(Icons.Rounded.MicOff, "tuner.permission.title".loc(), "tuner.permission.body".loc(), "tuner.permission.action".loc()) {
                    if (!asked) {
                        launcher.launch(Manifest.permission.RECORD_AUDIO)
                    } else {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
                        runCatching { context.startActivity(intent) }
                    }
                }
                model.failed -> StatusCard(Icons.Rounded.Error, "tuner.error.title".loc(), "tuner.error.body".loc(), "common.retry".loc()) { model.start() }
                else -> TunerContent(model, settings.referencePitch)
            }
        }
    }
}

@Composable
private fun TunerContent(model: TunerModel, reference: Double) {
    val string = model.displayString
    val haptics = rememberHaptics()
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Row(verticalAlignment = Alignment.Bottom) {
            Text(
                model.tuning.noteName(string),
                fontSize = 96.sp,
                fontWeight = FontWeight.ExtraBold,
                color = if (model.isInTune) InTune else MaterialTheme.colorScheme.onBackground
            )
            Text(
                "${model.tuning.notes[string] / 12 - 1}",
                fontSize = 28.sp,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(bottom = 18.dp)
            )
        }
        Text(
            if (model.hasSignal) "%.1f Hz".format(model.frequency) else "tuner.listening".loc(),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }

    Gauge(if (model.hasSignal) model.cents else 0.0, model.hasSignal)

    val status = when {
        !model.hasSignal -> "tuner.play".loc()
        model.isInTune -> "tuner.inTune".loc()
        model.cents < 0 -> "tuner.tuneUp".loc() + "  " + "%+.0f¢".format(model.cents)
        else -> "tuner.tuneDown".loc() + "  " + "%+.0f¢".format(model.cents)
    }
    Surface(shape = RoundedCornerShape(50), color = MaterialTheme.colorScheme.surfaceContainerHigh) {
        Text(
            status,
            modifier = Modifier.padding(horizontal = 20.dp, vertical = 10.dp),
            fontWeight = FontWeight.Bold,
            color = if (model.isInTune) InTune else MaterialTheme.colorScheme.onSurface
        )
    }

    Headstock(model) { selected ->
        haptics.tap()
        model.select(selected)
    }

    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        FilterChip(selected = model.autoDetect, onClick = { model.autoDetect = !model.autoDetect }, label = { Text("tuner.auto".loc()) })
        TextButton(onClick = { model.reset() }) {
            Icon(Icons.Rounded.Refresh, contentDescription = null, modifier = Modifier.size(18.dp))
            HorizontalSpace(6.dp)
            Text("tuner.reset".loc())
        }
        Box(Modifier.weight(1f))
        Text("A4 = ${reference.toInt()} Hz", style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
private fun Gauge(cents: Double, active: Boolean) {
    val ink = MaterialTheme.colorScheme.onSurface
    val accent = MaterialTheme.colorScheme.primary
    val angle by animateFloatAsState((cents / 50 * 60).coerceIn(-60.0, 60.0).toFloat(), spring(dampingRatio = 0.7f, stiffness = 140f), label = "needle")
    val needle = when {
        !active -> MaterialTheme.colorScheme.onSurfaceVariant
        abs(cents) < 4 -> InTune
        else -> accent
    }
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(170.dp)
        ) {
            val center = Offset(size.width / 2, size.height - 6.dp.toPx())
            val radius = min(size.width / 2 - 12.dp.toPx(), size.height - 14.dp.toPx())
            fun point(distance: Float, degrees: Float): Offset {
                val radians = Math.toRadians(degrees.toDouble())
                return Offset(center.x + distance * sin(radians).toFloat(), center.y - distance * cos(radians).toFloat())
            }
            for (step in -10..10) {
                val major = step % 5 == 0
                val inner = radius - if (major) 24.dp.toPx() else 13.dp.toPx()
                val color = if (step == 0) InTune else ink.copy(alpha = if (major) 0.5f else 0.2f)
                drawLine(color, point(inner, step * 6f), point(radius, step * 6f), strokeWidth = if (major) 3.dp.toPx() else 2.dp.toPx(), cap = StrokeCap.Round)
            }
            drawArc(
                InTune.copy(alpha = 0.7f),
                startAngle = -96f,
                sweepAngle = 12f,
                useCenter = false,
                topLeft = Offset(center.x - radius - 9.dp.toPx(), center.y - radius - 9.dp.toPx()),
                size = Size((radius + 9.dp.toPx()) * 2, (radius + 9.dp.toPx()) * 2),
                style = Stroke(5.dp.toPx(), cap = StrokeCap.Round)
            )
            drawLine(needle, center, point(radius - 4.dp.toPx(), angle), strokeWidth = 5.dp.toPx(), cap = StrokeCap.Round)
            drawCircle(needle, 9.dp.toPx(), center)
        }
    }
}

@Composable
private fun Headstock(model: TunerModel, onSelect: (Int) -> Unit) {
    val leftHanded = app().settings.leftHanded
    val active = if (model.hasSignal || !model.autoDetect) model.displayString else null
    val ink = MaterialTheme.colorScheme.onSurface
    val accent = MaterialTheme.colorScheme.primary
    val wood = MaterialTheme.colorScheme.surfaceContainerHigh
    val outline = MaterialTheme.colorScheme.outline
    CompositionLocalProvider(LocalLayoutDirection provides if (leftHanded) LayoutDirection.Rtl else LayoutDirection.Ltr) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            Column(verticalArrangement = Arrangement.spacedBy(22.dp)) {
                listOf(2, 1, 0).forEach { Peg(model, it, active, onSelect) }
            }
            Canvas(Modifier.size(112.dp, 236.dp)) {
                val w = size.width
                val h = size.height
                val shape = Path().apply {
                    moveTo(w * 0.27f, h)
                    lineTo(w * 0.04f, h * 0.16f)
                    quadraticBezierTo(0f, 0f, w / 2, 0f)
                    quadraticBezierTo(w, 0f, w * 0.96f, h * 0.16f)
                    lineTo(w * 0.73f, h)
                    close()
                }
                drawPath(shape, wood)
                drawPath(shape, outline, style = Stroke(1.dp.toPx()))
                val rows = listOf(0.74f, 0.48f, 0.22f)
                for (string in 0 until 6) {
                    val nutX = w * (0.33f + string * 0.068f)
                    val left = string < 3
                    val row = if (left) rows[string] else rows[5 - string]
                    var postX = if (left) w * 0.2f else w * 0.8f
                    var nut = nutX
                    if (leftHanded) {
                        postX = w - postX
                        nut = w - nutX
                    }
                    val post = Offset(postX, h * row)
                    val highlighted = string == active
                    drawLine(
                        if (highlighted) accent else ink.copy(alpha = 0.55f),
                        Offset(nut, h - 4.dp.toPx()),
                        post,
                        strokeWidth = if (highlighted) 2.4.dp.toPx() else (0.8f + (5 - string) * 0.22f).dp.toPx()
                    )
                    drawCircle(ink.copy(alpha = 0.3f), 7.dp.toPx(), post)
                    drawCircle(ink.copy(alpha = 0.5f), 7.dp.toPx(), post, style = Stroke(1.dp.toPx()))
                }
                drawRoundRectSafe(w, h, ink)
            }
            Column(verticalArrangement = Arrangement.spacedBy(22.dp)) {
                listOf(3, 4, 5).forEach { Peg(model, it, active, onSelect) }
            }
        }
    }
}

private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawRoundRectSafe(w: Float, h: Float, ink: Color) {
    drawRect(ink.copy(alpha = 0.7f), topLeft = Offset(w * 0.27f, h - 8.dp.toPx()), size = Size(w * 0.46f, 6.dp.toPx()))
}

@Composable
private fun Peg(model: TunerModel, string: Int, active: Int?, onSelect: (Int) -> Unit) {
    val isActive = string == active
    Box {
        Box(
            Modifier
                .size(58.dp)
                .clip(CircleShape)
                .background(if (isActive) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceContainerHigh)
                .clickable { onSelect(string) },
            contentAlignment = Alignment.Center
        ) {
            Text(
                model.tuning.noteName(string),
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                color = if (isActive) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurface
            )
        }
        if (string in model.tunedStrings) {
            Box(
                Modifier
                    .align(Alignment.TopEnd)
                    .offset(x = 4.dp, y = (-4).dp)
                    .size(20.dp)
                    .background(MaterialTheme.colorScheme.background, CircleShape)
                    .padding(2.dp)
                    .background(InTune, CircleShape),
                contentAlignment = Alignment.Center
            ) {
                Icon(Icons.Rounded.Check, contentDescription = null, tint = Color.Black, modifier = Modifier.size(12.dp))
            }
        }
    }
}
