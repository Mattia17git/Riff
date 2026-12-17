@file:OptIn(ExperimentalMaterial3Api::class)

package app.riff.guitar.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Code
import androidx.compose.material.icons.rounded.DeleteOutline
import androidx.compose.material.icons.rounded.GraphicEq
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Key
import androidx.compose.material.icons.rounded.LinkOff
import androidx.compose.material.icons.rounded.MusicNote
import androidx.compose.material.icons.rounded.Replay
import androidx.compose.material.icons.rounded.SystemUpdate
import androidx.compose.material.icons.rounded.Update
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import app.riff.guitar.BuildConfig
import app.riff.guitar.core.loc
import app.riff.guitar.core.locf
import app.riff.guitar.music.AccidentalPreference
import app.riff.guitar.music.Tuning
import app.riff.guitar.services.Links
import app.riff.guitar.services.UpdateService
import kotlinx.coroutines.launch

@Composable
fun SettingsScreen() {
    val container = app()
    val settings = container.settings
    val spotify = container.spotify
    val updates = container.updates
    val library = container.library
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var confirmClear by remember { mutableStateOf(false) }
    var showDeveloper by remember { mutableStateOf(false) }

    ScreenScaffold("tab.settings".loc()) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(top = padding.calculateTopPadding(), start = 16.dp, end = 16.dp, bottom = 32.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Group("settings.appearance".loc()) {
                Box(Modifier.padding(12.dp)) { ThemePicker() }
            }

            Group("settings.language".loc()) {
                Box(Modifier.padding(12.dp)) { LanguageMenu() }
            }

            Group("settings.music".loc()) {
                PreferencesList()
                MenuRow(
                    title = "settings.accidentals".loc(),
                    value = settings.accidentals.title,
                    options = AccidentalPreference.entries.map { it.title },
                    selected = settings.accidentals.ordinal
                ) { settings.accidentals = AccidentalPreference.entries[it] }
                MenuRow(
                    title = "settings.defaultTuning".loc(),
                    value = settings.tunerTuning.name,
                    options = Tuning.all.map { it.name },
                    selected = Tuning.all.indexOfFirst { it.id == settings.tunerTuningId }
                ) { settings.tunerTuningId = Tuning.all[it].id }
            }

            Group("Spotify") {
                if (spotify.isConnected) {
                    SpotifyAccountCard()
                    ActionRow(
                        title = "spotify.disconnect".loc(),
                        icon = { Icon(Icons.Rounded.LinkOff, contentDescription = null, tint = MaterialTheme.colorScheme.error) },
                        onClick = { spotify.disconnect() }
                    )
                } else {
                    Box(Modifier.padding(12.dp)) { SpotifyConnectButton() }
                }
                ActionRow(
                    title = "spotify.developer.title".loc(),
                    icon = { Icon(Icons.Rounded.Key, contentDescription = null) },
                    onClick = { showDeveloper = !showDeveloper }
                )
                if (showDeveloper) Box(Modifier.padding(12.dp)) { SpotifyDeveloperCard() }
            }

            if (updates.isAvailable) {
                Group("settings.updates".loc()) {
                    ListItem(
                        headlineContent = { Text("update.auto".loc()) },
                        leadingContent = { Icon(Icons.Rounded.Update, contentDescription = null) },
                        trailingContent = { Switch(checked = updates.autoCheck, onCheckedChange = { updates.updateAutoCheck(it) }) },
                        colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                    )
                    ListItem(
                        headlineContent = { Text("update.check".loc()) },
                        leadingContent = { Icon(Icons.Rounded.SystemUpdate, contentDescription = null) },
                        trailingContent = {
                            when (updates.status) {
                                UpdateService.Status.CHECKING -> CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp)
                                UpdateService.Status.UP_TO_DATE -> Text("update.upToDate".loc(), color = MaterialTheme.colorScheme.onSurfaceVariant)
                                UpdateService.Status.AVAILABLE -> Text("update.availableShort".locf(updates.latest?.version ?: ""), fontWeight = FontWeight.Bold)
                                UpdateService.Status.FAILED -> Text("update.failed".loc(), color = MaterialTheme.colorScheme.onSurfaceVariant)
                                UpdateService.Status.IDLE -> {}
                            }
                        },
                        modifier = Modifier.clickable(enabled = updates.status != UpdateService.Status.CHECKING) {
                            scope.launch { updates.check(userInitiated = true) }
                        },
                        colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                    )
                }
            }

            Group("settings.general".loc()) {
                ActionRow(
                    title = "settings.showWelcome".loc(),
                    icon = { Icon(Icons.Rounded.Replay, contentDescription = null) },
                    onClick = { settings.restartOnboarding() }
                )
                ActionRow(
                    title = "settings.clearHistory".loc(),
                    icon = { Icon(Icons.Rounded.DeleteOutline, contentDescription = null, tint = MaterialTheme.colorScheme.error) },
                    onClick = { confirmClear = true }
                )
            }

            Group("settings.about".loc()) {
                ListItem(
                    headlineContent = { Text("settings.version".loc()) },
                    leadingContent = { Icon(Icons.Rounded.Info, contentDescription = null) },
                    trailingContent = { Text("${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})", color = MaterialTheme.colorScheme.onSurfaceVariant) },
                    colors = ListItemDefaults.colors(containerColor = Color.Transparent)
                )
                updates.repository?.let { repository ->
                    ActionRow(
                        title = "settings.source".loc(),
                        icon = { Icon(Icons.Rounded.Code, contentDescription = null) },
                        onClick = { Links.open(context, "https://github.com/$repository") }
                    )
                }
                Text(
                    "settings.credits".loc(),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(16.dp)
                )
            }
        }
    }

    if (confirmClear) {
        AlertDialog(
            onDismissRequest = { confirmClear = false },
            title = { Text("settings.clearHistory.confirm".loc()) },
            confirmButton = {
                TextButton(onClick = {
                    library.clearHistory()
                    confirmClear = false
                }) { Text("settings.clearHistory".loc(), color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = {
                TextButton(onClick = { confirmClear = false }) { Text("update.later".loc()) }
            }
        )
    }
}

@Composable
private fun Group(title: String, content: @Composable () -> Unit) {
    Text(
        title,
        style = MaterialTheme.typography.labelLarge,
        fontWeight = FontWeight.Bold,
        color = MaterialTheme.colorScheme.primary,
        modifier = Modifier.padding(start = 8.dp, top = 16.dp, bottom = 4.dp)
    )
    ElevatedCard(Modifier.fillMaxWidth()) {
        Column { content() }
    }
}

@Composable
private fun ActionRow(title: String, icon: @Composable () -> Unit, onClick: () -> Unit) {
    ListItem(
        headlineContent = { Text(title) },
        leadingContent = icon,
        modifier = Modifier.clickable(onClick = onClick),
        colors = ListItemDefaults.colors(containerColor = Color.Transparent)
    )
}

@Composable
private fun MenuRow(title: String, value: String, options: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    var expanded by remember { mutableStateOf(false) }
    Box {
        ListItem(
            headlineContent = { Text(title) },
            leadingContent = { Icon(if (title == "settings.defaultTuning".loc()) Icons.Rounded.GraphicEq else Icons.Rounded.MusicNote, contentDescription = null) },
            trailingContent = { Text(value, color = MaterialTheme.colorScheme.onSurfaceVariant) },
            modifier = Modifier.clickable { expanded = true },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
        DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
            options.forEachIndexed { index, option ->
                DropdownMenuItem(
                    text = { Text(option) },
                    onClick = {
                        expanded = false
                        onSelect(index)
                    },
                    trailingIcon = { if (index == selected) Icon(Icons.Rounded.Check, contentDescription = null) }
                )
            }
        }
    }
}
