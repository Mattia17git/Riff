@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalFoundationApi::class)

package app.riff.guitar.ui

import android.os.Build
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.ContentCopy
import androidx.compose.material.icons.rounded.GraphicEq
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Key
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material.icons.rounded.Language
import androidx.compose.material.icons.rounded.Link
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.MusicNote
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Smartphone
import androidx.compose.material.icons.rounded.TextFields
import androidx.compose.material.icons.rounded.TouchApp
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material.icons.rounded.Vibration
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.riff.guitar.core.AppLanguage
import app.riff.guitar.core.AppTheme
import app.riff.guitar.core.loc
import app.riff.guitar.music.NoteNaming
import app.riff.guitar.services.Links
import app.riff.guitar.services.SpotifyService
import kotlinx.coroutines.launch

@Composable
fun OnboardingScreen() {
    val container = app()
    val settings = container.settings
    val spotify = container.spotify
    val haptics = rememberHaptics()
    val scope = rememberCoroutineScope()
    val lastStep = 3
    val pager = rememberPagerState(initialPage = settings.onboardingStep) { lastStep + 1 }

    LaunchedEffect(pager.currentPage) { settings.onboardingStep = pager.currentPage }

    Column(
        Modifier
            .fillMaxSize()
            .safeDrawingPadding()
    ) {
        Row(
            Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(
                onClick = { scope.launch { pager.animateScrollToPage(pager.currentPage - 1) } },
                enabled = pager.currentPage > 0,
                modifier = Modifier.alpha(if (pager.currentPage > 0) 1f else 0f)
            ) {
                Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = null)
            }
            Row(Modifier.weight(1f), horizontalArrangement = Arrangement.Center) {
                (0..lastStep).forEach { index ->
                    Box(
                        Modifier
                            .padding(horizontal = 3.dp)
                            .size(width = if (index == pager.currentPage) 26.dp else 8.dp, height = 8.dp)
                            .background(
                                if (index == pager.currentPage) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                                CircleShape
                            )
                    )
                }
            }
            Box(Modifier.size(48.dp))
        }

        HorizontalPager(state = pager, modifier = Modifier.weight(1f)) { page ->
            Column(
                Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 24.dp, vertical = 16.dp),
                verticalArrangement = Arrangement.spacedBy(20.dp)
            ) {
                when (page) {
                    0 -> WelcomeStep()
                    1 -> AppearanceStep()
                    2 -> PreferencesStep()
                    else -> SpotifyStep()
                }
            }
        }

        val title = when {
            pager.currentPage < lastStep -> "onboarding.continue".loc()
            spotify.isConnected -> "onboarding.start".loc()
            else -> "onboarding.skip".loc()
        }
        Button(
            onClick = {
                haptics.tap()
                if (pager.currentPage < lastStep) {
                    scope.launch { pager.animateScrollToPage(pager.currentPage + 1) }
                } else {
                    haptics.success()
                    settings.onboarded = true
                }
            },
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 24.dp, vertical = 12.dp)
                .height(56.dp)
        ) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun StepHeader(title: String, message: String) {
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(title, style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.ExtraBold, textAlign = TextAlign.Center)
        Text(message, style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
    }
}

@Composable
private fun WelcomeStep() {
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
        RiffLogo(112.dp, Modifier.padding(top = 16.dp))
        Text("Riff", fontSize = 52.sp, fontWeight = FontWeight.ExtraBold)
        Text("onboarding.welcome.tagline".loc(), style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
    }
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(vertical = 8.dp)) {
            FeatureItem(Icons.Rounded.MusicNote, "onboarding.feature.songs.title".loc(), "onboarding.feature.songs.body".loc())
            FeatureItem(Icons.Rounded.GraphicEq, "onboarding.feature.tuner.title".loc(), "onboarding.feature.tuner.body".loc())
            FeatureItem(Icons.Rounded.GridView, "onboarding.feature.chords.title".loc(), "onboarding.feature.chords.body".loc())
        }
    }
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text("onboarding.language".loc(), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
        LanguageMenu()
    }
}

@Composable
private fun FeatureItem(icon: ImageVector, title: String, body: String) {
    ListItem(
        headlineContent = { Text(title, fontWeight = FontWeight.Bold) },
        supportingContent = { Text(body) },
        leadingContent = {
            Box(
                Modifier
                    .size(44.dp)
                    .clip(RoundedCornerShape(13.dp))
                    .background(MaterialTheme.colorScheme.primary),
                contentAlignment = Alignment.Center
            ) {
                Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.onPrimary)
            }
        },
        colors = ListItemDefaults.colors(containerColor = Color.Transparent)
    )
}

@Composable
fun LanguageMenu() {
    val settings = app().settings
    var expanded by remember { mutableStateOf(false) }
    Box {
        OutlinedButton(onClick = { expanded = true }) {
            Icon(Icons.Rounded.Language, contentDescription = null, modifier = Modifier.size(18.dp))
            HorizontalSpace(8.dp)
            Text("${settings.language.flag}  ${settings.language.nativeName}")
            Icon(Icons.Rounded.KeyboardArrowDown, contentDescription = null)
        }
        DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
            AppLanguage.entries.forEach { language ->
                DropdownMenuItem(
                    text = { Text("${language.flag}  ${language.nativeName}") },
                    onClick = {
                        expanded = false
                        settings.language = language
                    },
                    trailingIcon = { if (language == settings.language) Icon(Icons.Rounded.Check, contentDescription = null) }
                )
            }
        }
    }
}

@Composable
private fun AppearanceStep() {
    StepHeader("onboarding.appearance.title".loc(), "onboarding.appearance.body".loc())
    DeviceCard()
    ThemePicker()
}

@Composable
fun DeviceCard() {
    val supported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
    ElevatedCard(Modifier.fillMaxWidth()) {
        ListItem(
            headlineContent = { Text("Android ${Build.VERSION.RELEASE}", fontWeight = FontWeight.Bold) },
            supportingContent = { Text(if (supported) "onboarding.appearance.dynamicReady".loc() else "onboarding.appearance.dynamicUnavailable".loc()) },
            leadingContent = { Icon(Icons.Rounded.Smartphone, contentDescription = null) },
            trailingContent = { Icon(if (supported) Icons.Rounded.CheckCircle else Icons.Rounded.Info, contentDescription = null) },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
    }
}

@Composable
fun ThemePicker() {
    val settings = app().settings
    val haptics = rememberHaptics()
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        AppTheme.entries.forEach { theme ->
            val selected = settings.theme == theme
            Card(
                onClick = {
                    if (theme.isSupported) {
                        haptics.tick()
                        settings.theme = theme
                    }
                },
                modifier = Modifier
                    .weight(1f)
                    .alpha(if (theme.isSupported) 1f else 0.5f),
                border = BorderStroke(if (selected) 2.dp else 1.dp, if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow)
            ) {
                Column(Modifier.padding(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    ThemePreview(theme)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(theme.title, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f), maxLines = 1)
                        when {
                            selected -> Icon(Icons.Rounded.CheckCircle, contentDescription = null, modifier = Modifier.size(18.dp), tint = MaterialTheme.colorScheme.primary)
                            !theme.isSupported -> Icon(Icons.Rounded.Lock, contentDescription = null, modifier = Modifier.size(16.dp))
                        }
                    }
                    Text(
                        if (theme.isSupported) theme.subtitle else "theme.requiresAndroid12".loc(),
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        minLines = 2,
                        maxLines = 2
                    )
                }
            }
        }
    }
}

@Composable
private fun ThemePreview(theme: AppTheme) {
    val context = LocalContext.current
    val (background, card, dot) = when (theme) {
        AppTheme.BLACK -> Triple(Color.Black, Color(0xFF1C1C1C), Color.White)
        AppTheme.WHITE -> Triple(Color.White, Color(0xFFEDEDED), Color.Black)
        AppTheme.MATERIAL_YOU -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val scheme = dynamicDarkColorScheme(context)
            Triple(scheme.surface, scheme.primaryContainer, scheme.primary)
        } else {
            Triple(Color(0xFF2A2A2A), Color(0xFF444444), Color(0xFF888888))
        }
    }
    Column(
        Modifier
            .fillMaxWidth()
            .height(84.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(background)
            .padding(8.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        repeat(2) {
            Row(
                Modifier
                    .fillMaxWidth()
                    .weight(1f)
                    .clip(RoundedCornerShape(8.dp))
                    .background(card)
                    .padding(horizontal = 8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Box(
                    Modifier
                        .size(9.dp)
                        .background(dot, CircleShape)
                )
                HorizontalSpace(6.dp)
                Box(
                    Modifier
                        .weight(1f)
                        .height(5.dp)
                        .background(dot.copy(alpha = 0.4f), CircleShape)
                )
            }
        }
    }
}

@Composable
private fun PreferencesStep() {
    StepHeader("onboarding.preferences.title".loc(), "onboarding.preferences.body".loc())
    ElevatedCard(Modifier.fillMaxWidth()) {
        PreferencesList()
    }
}

@Composable
fun PreferencesList() {
    val settings = app().settings
    Column(Modifier.padding(vertical = 8.dp)) {
        ListItem(
            headlineContent = { Text("settings.noteNames".loc()) },
            leadingContent = { Icon(Icons.Rounded.TextFields, contentDescription = null) },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
        SingleChoiceSegmentedButtonRow(
            Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp)
        ) {
            NoteNaming.entries.forEachIndexed { index, naming ->
                SegmentedButton(
                    selected = settings.noteNaming == naming,
                    onClick = { settings.noteNaming = naming },
                    shape = SegmentedButtonDefaults.itemShape(index, NoteNaming.entries.size)
                ) { Text(naming.sample) }
            }
        }
        ListItem(
            headlineContent = { Text("settings.leftHanded".loc()) },
            supportingContent = { Text("settings.leftHanded.footer".loc()) },
            leadingContent = { Icon(Icons.Rounded.TouchApp, contentDescription = null) },
            trailingContent = { Switch(checked = settings.leftHanded, onCheckedChange = { settings.leftHanded = it }) },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
        ListItem(
            headlineContent = { Text("settings.reference".loc()) },
            supportingContent = { Text("settings.reference.footer".loc()) },
            leadingContent = { Icon(Icons.Rounded.Tune, contentDescription = null) },
            trailingContent = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    TextButton(onClick = { settings.referencePitch = (settings.referencePitch - 1).coerceAtLeast(425.0) }) { Text("−") }
                    Text("${settings.referencePitch.toInt()} Hz", fontWeight = FontWeight.Bold)
                    TextButton(onClick = { settings.referencePitch = (settings.referencePitch + 1).coerceAtMost(455.0) }) { Text("+") }
                }
            },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
        ListItem(
            headlineContent = { Text("settings.haptics".loc()) },
            leadingContent = { Icon(Icons.Rounded.Vibration, contentDescription = null) },
            trailingContent = { Switch(checked = settings.haptics, onCheckedChange = { settings.haptics = it }) },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
    }
}

@Composable
private fun SpotifyStep() {
    val spotify = app().spotify
    var showDeveloper by remember { mutableStateOf(false) }
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(
            Modifier
                .padding(top = 16.dp)
                .size(104.dp)
                .background(MaterialTheme.colorScheme.secondaryContainer, CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Icon(Icons.Rounded.MusicNote, contentDescription = null, modifier = Modifier.size(48.dp))
        }
    }
    StepHeader("onboarding.spotify.title".loc(), "onboarding.spotify.body".loc())
    if (spotify.isConnected) SpotifyAccountCard() else SpotifyConnectButton()
    Text(
        "onboarding.spotify.optional".loc(),
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        textAlign = TextAlign.Center,
        modifier = Modifier.fillMaxWidth()
    )
    if (!spotify.isConnected) {
        TextButton(onClick = { showDeveloper = !showDeveloper }, modifier = Modifier.fillMaxWidth()) {
            Icon(Icons.Rounded.Key, contentDescription = null, modifier = Modifier.size(18.dp))
            HorizontalSpace(8.dp)
            Text("spotify.developer.title".loc())
        }
        if (showDeveloper) SpotifyDeveloperCard()
    }
}

@Composable
fun SpotifyConnectButton() {
    val spotify = app().spotify
    val context = LocalContext.current
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Button(
            onClick = { spotify.authorize(context) },
            modifier = Modifier
                .fillMaxWidth()
                .height(52.dp)
        ) {
            Icon(Icons.Rounded.Link, contentDescription = null)
            HorizontalSpace(8.dp)
            Text("spotify.connect".loc(), fontWeight = FontWeight.Bold)
        }
        spotify.lastError?.let {
            Text(it, color = MaterialTheme.colorScheme.error, style = MaterialTheme.typography.bodySmall, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
        }
    }
}

@Composable
fun SpotifyAccountCard() {
    val spotify = app().spotify
    ElevatedCard(Modifier.fillMaxWidth()) {
        ListItem(
            headlineContent = { Text(spotify.profileName ?: "Spotify", fontWeight = FontWeight.Bold) },
            overlineContent = { Text("spotify.connected".loc()) },
            leadingContent = {
                Box(
                    Modifier
                        .size(44.dp)
                        .clip(CircleShape)
                        .background(MaterialTheme.colorScheme.secondaryContainer),
                    contentAlignment = Alignment.Center
                ) {
                    val image = spotify.profileImage
                    if (image != null) Artwork(image, Modifier.fillMaxSize(), 22.dp) else Icon(Icons.Rounded.Person, contentDescription = null)
                }
            },
            trailingContent = { Icon(Icons.Rounded.CheckCircle, contentDescription = null) },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
    }
}

@Composable
fun SpotifyDeveloperCard() {
    val spotify = app().spotify
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    var copied by remember { mutableStateOf(false) }
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Text("spotify.developer.body".loc(), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            listOf("spotify.developer.step1", "spotify.developer.step2", "spotify.developer.step3").forEachIndexed { index, key ->
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Box(
                        Modifier
                            .size(22.dp)
                            .background(MaterialTheme.colorScheme.primary, CircleShape),
                        contentAlignment = Alignment.Center
                    ) {
                        Text("${index + 1}", color = MaterialTheme.colorScheme.onPrimary, style = MaterialTheme.typography.labelSmall, fontWeight = FontWeight.Bold)
                    }
                    Text(key.loc(), style = MaterialTheme.typography.bodyMedium)
                }
            }
            Card(colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerHighest)) {
                Row(Modifier.padding(start = 14.dp, end = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(SpotifyService.REDIRECT_URI, fontFamily = FontFamily.Monospace, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                    TextButton(onClick = {
                        clipboard.setText(AnnotatedString(SpotifyService.REDIRECT_URI))
                        copied = true
                    }) {
                        Icon(if (copied) Icons.Rounded.Check else Icons.Rounded.ContentCopy, contentDescription = null, modifier = Modifier.size(16.dp))
                        HorizontalSpace(6.dp)
                        Text(if (copied) "common.copied".loc() else "common.copy".loc())
                    }
                }
            }
            OutlinedTextField(
                value = spotify.customClientId,
                onValueChange = { spotify.updateClientId(it) },
                label = { Text("spotify.developer.placeholder".loc()) },
                singleLine = true,
                textStyle = MaterialTheme.typography.bodyMedium.copy(fontFamily = FontFamily.Monospace),
                modifier = Modifier.fillMaxWidth()
            )
            if (spotify.bundledClientId.isNotEmpty()) {
                Text("spotify.developer.bundled".loc(), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            FilledTonalButton(onClick = { Links.open(context, "https://developer.spotify.com/dashboard") }, modifier = Modifier.fillMaxWidth()) {
                Text("spotify.developer.open".loc())
            }
        }
    }
    Box(Modifier.width(1.dp))
}
