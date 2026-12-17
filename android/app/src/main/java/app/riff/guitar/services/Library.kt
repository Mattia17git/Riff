package app.riff.guitar.services

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import app.riff.guitar.BuildConfig
import org.json.JSONArray
import org.json.JSONObject

class LibraryStore(context: Context) {
    private val prefs = context.getSharedPreferences("riff.library", Context.MODE_PRIVATE)
    val recent = mutableStateListOf<Track>().apply { addAll(read("recent")) }
    val favorites = mutableStateListOf<Track>().apply { addAll(read("favorites")) }

    fun record(track: Track) {
        recent.removeAll { it.id == track.id }
        recent.add(0, track)
        while (recent.size > 30) recent.removeAt(recent.size - 1)
        write("recent", recent)
    }

    fun isFavorite(track: Track): Boolean = favorites.any { it.id == track.id }

    fun toggleFavorite(track: Track) {
        if (isFavorite(track)) favorites.removeAll { it.id == track.id } else favorites.add(0, track)
        write("favorites", favorites)
    }

    fun clearHistory() {
        recent.clear()
        write("recent", recent)
    }

    private fun read(key: String): List<Track> = try {
        val array = JSONArray(prefs.getString(key, "[]"))
        (0 until array.length()).map { Track.fromJson(array.getJSONObject(it)) }
    } catch (error: Exception) {
        emptyList()
    }

    private fun write(key: String, tracks: List<Track>) {
        val array = JSONArray()
        tracks.forEach { array.put(it.toJson()) }
        prefs.edit().putString(key, array.toString()).apply()
    }
}

data class AppRelease(val version: String, val build: Int, val notes: String, val apkUrl: String?, val pageUrl: String?)

class UpdateService(context: Context) {
    enum class Status { IDLE, CHECKING, UP_TO_DATE, AVAILABLE, FAILED }

    private val prefs = context.getSharedPreferences("riff.updates", Context.MODE_PRIVATE)

    var status by mutableStateOf(Status.IDLE)
        private set
    var latest by mutableStateOf<AppRelease?>(null)
        private set
    var presented by mutableStateOf<AppRelease?>(null)
    var autoCheck by mutableStateOf(prefs.getBoolean("auto", true))
        private set

    val repository: String? = BuildConfig.REPOSITORY.takeIf { it.contains("/") }
    val isAvailable: Boolean get() = repository != null
    val currentBuild: Int = BuildConfig.VERSION_CODE

    val siteUrl: String?
        get() {
            val parts = repository?.split("/", limit = 2) ?: return null
            if (parts.size != 2) return null
            return "https://${parts[0].lowercase()}.github.io/${parts[1]}/"
        }

    fun updateAutoCheck(value: Boolean) {
        autoCheck = value
        prefs.edit().putBoolean("auto", value).apply()
    }

    suspend fun checkOnLaunch() {
        if (!autoCheck || !isAvailable) return
        if (System.currentTimeMillis() - prefs.getLong("last", 0) < 4 * 3600 * 1000L) return
        check(userInitiated = false)
    }

    suspend fun check(userInitiated: Boolean) {
        val repository = repository ?: return
        status = Status.CHECKING
        try {
            val response = Http.request(
                "https://api.github.com/repos/$repository/releases/latest",
                headers = mapOf("Accept" to "application/vnd.github+json")
            )
            if (response.status != 200) throw IllegalStateException("Release lookup failed")
            val json = JSONObject(response.body)
            val tag = json.getString("tag_name").removePrefix("v")
            val parts = tag.split("-")
            val build = parts.lastOrNull()?.toIntOrNull() ?: throw IllegalStateException("Bad tag")
            val assets = json.optJSONArray("assets") ?: JSONArray()
            val apk = (0 until assets.length()).map { assets.getJSONObject(it) }
                .firstOrNull { it.optString("name").endsWith(".apk") }
                ?.optString("browser_download_url")
            val notes = json.optString("body").split("\n---").firstOrNull()?.trim().orEmpty()
            val release = AppRelease(parts.dropLast(1).joinToString("-").ifEmpty { tag }, build, notes, apk, siteUrl ?: json.optString("html_url"))
            prefs.edit().putLong("last", System.currentTimeMillis()).apply()
            latest = release
            if (release.build > currentBuild && apk != null) {
                status = Status.AVAILABLE
                if (userInitiated || release.build != prefs.getInt("skipped", 0)) presented = release
            } else {
                status = Status.UP_TO_DATE
            }
        } catch (error: Exception) {
            status = Status.FAILED
        }
    }

    fun skip(release: AppRelease) {
        prefs.edit().putInt("skipped", release.build).apply()
        presented = null
    }
}

object Links {
    fun share(context: Context, text: String) {
        val intent = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        runCatching { context.startActivity(Intent.createChooser(intent, null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
    }

    fun open(context: Context, url: String) {
        runCatching {
            context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    fun openInSpotify(context: Context, track: Track) {
        val id = track.spotifyId
        if (id != null) {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse("spotify:track:$id")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            val handled = context.packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY).isNotEmpty()
            if (handled) {
                runCatching { context.startActivity(intent) }
                return
            }
            open(context, track.spotifyUrl ?: "https://open.spotify.com/track/$id")
            return
        }
        open(context, track.spotifySearchUrl)
    }
}
