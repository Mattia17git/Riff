package app.riff.guitar.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.GraphicEq
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.LibraryMusic
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.SystemUpdate
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import app.riff.guitar.core.AppTab
import app.riff.guitar.core.loc
import app.riff.guitar.core.locf
import app.riff.guitar.services.Links

@Composable
fun RiffRoot() {
    val container = app()
    val settings = container.settings
    RiffTheme(settings.theme) {
        val direction = if (settings.language.isRightToLeft) LayoutDirection.Rtl else LayoutDirection.Ltr
        CompositionLocalProvider(LocalLayoutDirection provides direction) {
            key(settings.language, settings.noteNaming, settings.accidentals) {
                Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
                    if (settings.onboarded) MainScreen() else OnboardingScreen()
                }
            }
        }
    }
}

@Composable
private fun MainScreen() {
    val container = app()
    val settings = container.settings
    val updates = container.updates
    val haptics = rememberHaptics()

    LaunchedEffect(Unit) { updates.checkOnLaunch() }

    val tabs = listOf(
        Triple(AppTab.DISCOVER, "tab.discover", Icons.Rounded.LibraryMusic),
        Triple(AppTab.TUNER, "tab.tuner", Icons.Rounded.GraphicEq),
        Triple(AppTab.CHORDS, "tab.chords", Icons.Rounded.GridView),
        Triple(AppTab.METRONOME, "tab.metronome", Icons.Rounded.Timer),
        Triple(AppTab.SETTINGS, "tab.settings", Icons.Rounded.Settings)
    )

    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        bottomBar = {
            NavigationBar {
                tabs.forEach { (tab, key, icon) ->
                    NavigationBarItem(
                        selected = settings.selectedTab == tab,
                        onClick = {
                            haptics.tick()
                            settings.selectedTab = tab
                        },
                        icon = { Icon(icon, contentDescription = null) },
                        label = { Text(key.loc(), maxLines = 1) }
                    )
                }
            }
        }
    ) { padding ->
        Box(
            Modifier
                .fillMaxSize()
                .padding(padding)
        ) {
            when (settings.selectedTab) {
                AppTab.DISCOVER -> DiscoverScreen()
                AppTab.TUNER -> TunerScreen()
                AppTab.CHORDS -> ChordsScreen()
                AppTab.METRONOME -> MetronomeScreen()
                AppTab.SETTINGS -> SettingsScreen()
            }
        }
    }

    UpdateDialog()
}

@Composable
private fun UpdateDialog() {
    val container = app()
    val updates = container.updates
    val context = LocalContext.current
    val release = updates.presented ?: return
    AlertDialog(
        onDismissRequest = { updates.presented = null },
        icon = { Icon(Icons.Rounded.SystemUpdate, contentDescription = null) },
        title = { Text("update.title".loc(), fontWeight = FontWeight.Bold) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("update.body".locf(release.version, release.build))
                if (release.notes.isNotEmpty()) {
                    Text("update.whatsNew".loc(), style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold)
                    Text(release.notes, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        },
        confirmButton = {
            Button(onClick = {
                val url = release.apkUrl ?: release.pageUrl
                if (url != null) Links.open(context, url)
                updates.presented = null
            }) { Text("update.download".loc()) }
        },
        dismissButton = {
            TextButton(onClick = { updates.skip(release) }) { Text("update.later".loc()) }
        },
        modifier = Modifier.fillMaxWidth()
    )
}
