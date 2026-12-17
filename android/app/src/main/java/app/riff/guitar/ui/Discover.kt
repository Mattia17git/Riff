@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)

package app.riff.guitar.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.GraphicEq
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.SearchOff
import androidx.compose.material.icons.rounded.WifiOff
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SuggestionChip
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.riff.guitar.core.loc
import app.riff.guitar.music.SongBook
import app.riff.guitar.services.CatalogService
import app.riff.guitar.services.SpotifyService
import app.riff.guitar.services.Track
import kotlinx.coroutines.delay
import java.util.Calendar

class DiscoverModel {
    var query by mutableStateOf("")
    var openTrack by mutableStateOf<Track?>(null)
    var nowPlaying by mutableStateOf<Track?>(null)
    var topTracks by mutableStateOf<List<Track>>(emptyList())
    var recentTracks by mutableStateOf<List<Track>>(emptyList())
    var likedTracks by mutableStateOf<List<Track>>(emptyList())
    var results by mutableStateOf<List<Track>>(emptyList())
    var searching by mutableStateOf(false)
    var failed by mutableStateOf(false)

    suspend fun loadHome(spotify: SpotifyService) {
        if (!spotify.isConnected) {
            nowPlaying = null
            topTracks = emptyList()
            recentTracks = emptyList()
            likedTracks = emptyList()
            return
        }
        nowPlaying = runCatching { spotify.playback()?.track }.getOrNull()
        topTracks = runCatching { spotify.topTracks() }.getOrDefault(emptyList())
        recentTracks = runCatching { spotify.recentlyPlayed() }.getOrDefault(emptyList())
        likedTracks = runCatching { spotify.savedTracks() }.getOrDefault(emptyList())
    }

    suspend fun search(text: String, spotify: SpotifyService) {
        val trimmed = text.trim()
        if (trimmed.isEmpty()) {
            results = emptyList()
            return
        }
        searching = true
        failed = false
        try {
            if (spotify.isConnected) {
                val found = runCatching { spotify.search(trimmed) }.getOrDefault(emptyList())
                if (found.isNotEmpty()) {
                    results = found
                    return
                }
            }
            results = CatalogService.search(trimmed)
        } catch (error: Exception) {
            failed = true
            results = emptyList()
        } finally {
            searching = false
        }
    }
}

@Composable
fun DiscoverScreen() {
    val container = app()
    val model = container.discover
    val spotify = container.spotify
    val library = container.library

    val open = model.openTrack
    if (open != null) {
        BackHandler { model.openTrack = null }
        SongScreen(open, onBack = { model.openTrack = null })
        return
    }

    LaunchedEffect(model.query) {
        delay(350)
        model.search(model.query, spotify)
    }
    LaunchedEffect(spotify.isConnected) {
        if (model.topTracks.isEmpty()) model.loadHome(spotify)
    }

    ScreenScaffold("tab.discover".loc()) { padding ->
        LazyColumn(
            contentPadding = PaddingValues(top = padding.calculateTopPadding(), bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(20.dp)
        ) {
            item {
                OutlinedTextField(
                    value = model.query,
                    onValueChange = { model.query = it },
                    placeholder = { Text("discover.search.prompt".loc()) },
                    leadingIcon = { Icon(Icons.Rounded.Search, contentDescription = null) },
                    trailingIcon = {
                        if (model.query.isNotEmpty()) {
                            IconButton(onClick = { model.query = "" }) { Icon(Icons.Rounded.Close, contentDescription = null) }
                        }
                    },
                    singleLine = true,
                    shape = RoundedCornerShape(28.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp)
                )
            }

            if (model.query.isBlank()) {
                item { Greeting(spotify.profileName) }
                if (spotify.isConnected) {
                    model.nowPlaying?.let { track ->
                        item { NowPlayingCard(track) { model.openTrack = track } }
                    }
                } else {
                    item { ConnectSpotifyCard() }
                }
                if (library.recent.isNotEmpty()) item { TrackShelf("discover.recent".loc(), library.recent.toList()) { model.openTrack = it } }
                if (library.favorites.isNotEmpty()) item { TrackShelf("discover.favorites".loc(), library.favorites.toList()) { model.openTrack = it } }
                if (model.topTracks.isNotEmpty()) item { TrackShelf("discover.top".loc(), model.topTracks) { model.openTrack = it } }
                if (model.recentTracks.isNotEmpty()) item { TrackShelf("discover.recentlyPlayed".loc(), model.recentTracks) { model.openTrack = it } }
                if (model.likedTracks.isNotEmpty()) item { TrackShelf("discover.liked".loc(), model.likedTracks) { model.openTrack = it } }
                item {
                    Column(Modifier.padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        SectionHeader("discover.try".loc(), "discover.try.subtitle".loc())
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            SongBook.sheets.forEach { sheet ->
                                SuggestionChip(onClick = { model.query = sheet.searchQuery }, label = { Text(sheet.title) })
                            }
                        }
                    }
                }
            } else {
                when {
                    model.searching && model.results.isEmpty() -> item {
                        Box(
                            Modifier
                                .fillMaxWidth()
                                .padding(top = 48.dp),
                            contentAlignment = Alignment.Center
                        ) { CircularProgressIndicator() }
                    }
                    model.failed -> item {
                        Box(Modifier.padding(horizontal = 16.dp)) {
                            StatusCard(Icons.Rounded.WifiOff, "discover.error.title".loc(), "discover.error.body".loc())
                        }
                    }
                    model.results.isEmpty() && !model.searching -> item {
                        Box(Modifier.padding(horizontal = 16.dp)) {
                            StatusCard(Icons.Rounded.SearchOff, "discover.empty.title".loc(), "discover.empty.body".loc())
                        }
                    }
                    else -> items(model.results, key = { it.id }) { track ->
                        TrackRow(track) { model.openTrack = track }
                    }
                }
            }
        }
    }
}

@Composable
private fun Greeting(name: String?) {
    val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
    val key = when (hour) {
        in 5..11 -> "discover.greeting.morning"
        in 12..17 -> "discover.greeting.afternoon"
        else -> "discover.greeting.evening"
    }
    val first = name?.split(" ")?.firstOrNull()?.takeIf { it.isNotEmpty() }
    Column(Modifier.padding(horizontal = 16.dp)) {
        Text(if (first != null) "${key.loc()}, $first" else key.loc(), style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text("discover.headline".loc(), style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun NowPlayingCard(track: Track, onClick: () -> Unit) {
    ElevatedCard(
        onClick = onClick,
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
    ) {
        ListItem(
            overlineContent = { Text("discover.nowPlaying".loc(), fontWeight = FontWeight.Bold) },
            headlineContent = { Text(track.title, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis) },
            supportingContent = { Text(track.artist, maxLines = 1, overflow = TextOverflow.Ellipsis) },
            leadingContent = { Artwork(track.artworkUrl, Modifier.size(64.dp), 12.dp) },
            trailingContent = { Icon(Icons.Rounded.GraphicEq, contentDescription = null) },
            colors = ListItemDefaults.colors(containerColor = Color.Transparent)
        )
    }
}

@Composable
private fun ConnectSpotifyCard() {
    ElevatedCard(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
    ) {
        Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("discover.connect.title".loc(), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            Text("discover.connect.body".loc(), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            SpotifyConnectButton()
        }
    }
}

@Composable
private fun TrackShelf(title: String, tracks: List<Track>, onOpen: (Track) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        SectionHeader(title, modifier = Modifier.padding(horizontal = 16.dp))
        LazyRow(contentPadding = PaddingValues(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            items(tracks, key = { it.id }) { track ->
                Column(
                    Modifier
                        .width(148.dp)
                        .clickable { onOpen(track) },
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Artwork(track.artworkUrl, Modifier.size(148.dp), 18.dp)
                    Text(track.title, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(track.artist, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
            }
        }
    }
}

@Composable
private fun TrackRow(track: Track, onClick: () -> Unit) {
    ListItem(
        headlineContent = { Text(track.title, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis) },
        supportingContent = { Text(track.artist, maxLines = 1, overflow = TextOverflow.Ellipsis) },
        leadingContent = { Artwork(track.artworkUrl, Modifier.size(56.dp), 12.dp) },
        trailingContent = {
            if (track.durationMs > 0) Text(track.durationText, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
        },
        modifier = Modifier.clickable(onClick = onClick),
        colors = ListItemDefaults.colors(containerColor = Color.Transparent)
    )
}

