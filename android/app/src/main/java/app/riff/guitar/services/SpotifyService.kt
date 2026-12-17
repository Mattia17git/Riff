package app.riff.guitar.services

import android.content.Context
import android.net.Uri
import android.util.Base64
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import app.riff.guitar.BuildConfig
import app.riff.guitar.core.loc
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.UUID

data class PlaybackSnapshot(val track: Track?, val isPlaying: Boolean, val progress: Double, val fetchedAt: Long)

class SpotifyException(val reason: Reason) : Exception() {
    enum class Reason { CLIENT_ID, AUTH, NOT_CONNECTED, EXPIRED, DEVICE, PREMIUM, SERVER }

    override val message: String
        get() = when (reason) {
            Reason.CLIENT_ID -> "spotify.error.clientID".loc()
            Reason.AUTH -> "spotify.error.auth".loc()
            Reason.NOT_CONNECTED -> "spotify.error.notConnected".loc()
            Reason.EXPIRED -> "spotify.error.expired".loc()
            Reason.DEVICE -> "spotify.error.device".loc()
            Reason.PREMIUM -> "spotify.error.premium".loc()
            Reason.SERVER -> "spotify.error.generic".loc()
        }
}

class SpotifyService(context: Context, private val scope: CoroutineScope) {
    private val prefs = context.getSharedPreferences("riff.spotify", Context.MODE_PRIVATE)

    var isConnected by mutableStateOf(prefs.getString("refresh", null) != null)
        private set
    var profileName by mutableStateOf<String?>(null)
        private set
    var profileImage by mutableStateOf<String?>(null)
        private set
    var lastError by mutableStateOf<String?>(null)
    var customClientId by mutableStateOf(prefs.getString("clientId", "") ?: "")
        private set

    val bundledClientId: String = BuildConfig.SPOTIFY_CLIENT_ID.trim()
    val clientId: String get() = customClientId.trim().ifEmpty { bundledClientId }
    val hasClientId: Boolean get() = clientId.isNotEmpty()

    init {
        if (isConnected) scope.launch { loadProfile() }
    }

    fun updateClientId(value: String) {
        customClientId = value
        prefs.edit().putString("clientId", value).apply()
    }

    fun authorize(context: Context) {
        lastError = null
        if (!hasClientId) {
            lastError = SpotifyException(SpotifyException.Reason.CLIENT_ID).message
            return
        }
        val verifier = randomVerifier()
        val state = UUID.randomUUID().toString()
        prefs.edit().putString("verifier", verifier).putString("state", state).apply()
        val url = Uri.parse("https://accounts.spotify.com/authorize").buildUpon()
            .appendQueryParameter("client_id", clientId)
            .appendQueryParameter("response_type", "code")
            .appendQueryParameter("redirect_uri", REDIRECT_URI)
            .appendQueryParameter("code_challenge_method", "S256")
            .appendQueryParameter("code_challenge", challenge(verifier))
            .appendQueryParameter("state", state)
            .appendQueryParameter("scope", SCOPES.joinToString(" "))
            .build()
        CustomTabsIntent.Builder().build().launchUrl(context, url)
    }

    suspend fun handleCallback(uri: Uri) {
        val code = uri.getQueryParameter("code")
        val state = uri.getQueryParameter("state")
        if (code == null || state == null || state != prefs.getString("state", null)) {
            if (uri.getQueryParameter("error") != "access_denied") lastError = SpotifyException(SpotifyException.Reason.AUTH).message
            return
        }
        val verifier = prefs.getString("verifier", null) ?: return
        try {
            requestTokens(
                mapOf(
                    "grant_type" to "authorization_code",
                    "code" to code,
                    "redirect_uri" to REDIRECT_URI,
                    "client_id" to clientId,
                    "code_verifier" to verifier
                )
            )
            isConnected = true
            lastError = null
            loadProfile()
        } catch (error: Exception) {
            lastError = (error as? SpotifyException)?.message ?: SpotifyException(SpotifyException.Reason.AUTH).message
        }
    }

    fun disconnect() {
        prefs.edit().remove("access").remove("refresh").remove("expires").apply()
        isConnected = false
        profileName = null
        profileImage = null
    }

    suspend fun loadProfile() {
        val response = runCatching { send("/me") }.getOrNull() ?: return
        if (response.status != 200) return
        val me = JSONObject(response.body)
        profileName = me.optString("display_name").takeIf { it.isNotEmpty() && it != "null" } ?: me.optString("id")
        profileImage = me.optJSONArray("images")?.optJSONObject(0)?.optString("url")
    }

    suspend fun search(query: String): List<Track> {
        val response = send("/search?q=${Http.encode(query)}&type=track&limit=10")
        check(response)
        val items = JSONObject(response.body).optJSONObject("tracks")?.optJSONArray("items") ?: JSONArray()
        return tracks(items) { it }
    }

    suspend fun topTracks(): List<Track> {
        val response = send("/me/top/tracks?limit=20&time_range=short_term")
        check(response)
        return tracks(JSONObject(response.body).optJSONArray("items") ?: JSONArray()) { it }
    }

    suspend fun recentlyPlayed(): List<Track> {
        val response = send("/me/player/recently-played?limit=20")
        check(response)
        return tracks(JSONObject(response.body).optJSONArray("items") ?: JSONArray()) { it.optJSONObject("track") }.distinctBy { it.id }
    }

    suspend fun savedTracks(): List<Track> {
        val response = send("/me/tracks?limit=20")
        check(response)
        return tracks(JSONObject(response.body).optJSONArray("items") ?: JSONArray()) { it.optJSONObject("track") }
    }

    suspend fun playback(): PlaybackSnapshot? {
        val response = send("/me/player/currently-playing")
        if (response.status == 204 || response.body.isBlank()) return null
        check(response)
        val json = JSONObject(response.body)
        return PlaybackSnapshot(
            json.optJSONObject("item")?.let { track(it) },
            json.optBoolean("is_playing"),
            json.optLong("progress_ms") / 1000.0,
            System.currentTimeMillis()
        )
    }

    suspend fun play(track: Track) {
        val uri = track.spotifyUri ?: throw SpotifyException(SpotifyException.Reason.NOT_CONNECTED)
        val body = JSONObject().put("uris", JSONArray().put(uri)).toString()
        checkPlayback(send("/me/player/play", "PUT", body))
    }

    suspend fun pause() {
        checkPlayback(send("/me/player/pause", "PUT"))
    }

    private fun check(response: Http.Response) {
        if (response.status !in 200..299) throw SpotifyException(SpotifyException.Reason.SERVER)
    }

    private fun checkPlayback(response: Http.Response) {
        when (response.status) {
            in 200..299 -> return
            404 -> throw SpotifyException(SpotifyException.Reason.DEVICE)
            403 -> throw SpotifyException(SpotifyException.Reason.PREMIUM)
            else -> throw SpotifyException(SpotifyException.Reason.SERVER)
        }
    }

    private suspend fun send(path: String, method: String = "GET", body: String? = null): Http.Response {
        val token = accessToken()
        val response = Http.request(
            "https://api.spotify.com/v1$path",
            method,
            mapOf("Authorization" to "Bearer $token"),
            body,
            if (body != null) "application/json" else null
        )
        if (response.status == 401) {
            prefs.edit().putLong("expires", 0).apply()
            throw SpotifyException(SpotifyException.Reason.EXPIRED)
        }
        return response
    }

    private suspend fun accessToken(): String {
        val refresh = prefs.getString("refresh", null) ?: throw SpotifyException(SpotifyException.Reason.NOT_CONNECTED)
        val access = prefs.getString("access", null)
        if (access != null && prefs.getLong("expires", 0) > System.currentTimeMillis()) return access
        try {
            requestTokens(mapOf("grant_type" to "refresh_token", "refresh_token" to refresh, "client_id" to clientId))
        } catch (error: SpotifyException) {
            if (error.reason == SpotifyException.Reason.AUTH) {
                disconnect()
                throw SpotifyException(SpotifyException.Reason.EXPIRED)
            }
            throw error
        }
        return prefs.getString("access", null) ?: throw SpotifyException(SpotifyException.Reason.EXPIRED)
    }

    private suspend fun requestTokens(parameters: Map<String, String>) {
        val form = parameters.entries.joinToString("&") { "${Http.encode(it.key)}=${Http.encode(it.value)}" }
        val response = Http.request(
            "https://accounts.spotify.com/api/token",
            "POST",
            emptyMap(),
            form,
            "application/x-www-form-urlencoded"
        )
        if (response.status != 200) {
            throw SpotifyException(if (response.status in 400..499) SpotifyException.Reason.AUTH else SpotifyException.Reason.SERVER)
        }
        val json = JSONObject(response.body)
        val expires = System.currentTimeMillis() + (json.optLong("expires_in", 3600) - 60) * 1000
        val editor = prefs.edit()
            .putString("access", json.getString("access_token"))
            .putLong("expires", expires)
        json.optString("refresh_token").takeIf { it.isNotEmpty() }?.let { editor.putString("refresh", it) }
        editor.apply()
    }

    private fun tracks(items: JSONArray, extract: (JSONObject) -> JSONObject?): List<Track> =
        (0 until items.length()).mapNotNull { index -> items.optJSONObject(index)?.let(extract)?.let { track(it) } }

    private fun track(json: JSONObject): Track? {
        val id = json.optString("id").takeIf { it.isNotEmpty() && it != "null" } ?: return null
        val artists = json.optJSONArray("artists") ?: JSONArray()
        val album = json.optJSONObject("album")
        val images = album?.optJSONArray("images") ?: JSONArray()
        val artwork = (0 until images.length()).mapNotNull { images.optJSONObject(it) }
            .sortedByDescending { it.optInt("width") }
            .firstOrNull { it.optInt("width", 640) <= 700 }
            ?.optString("url")
        return Track(
            "spotify:$id",
            json.optString("name"),
            (0 until artists.length()).joinToString(", ") { artists.getJSONObject(it).optString("name") },
            album?.optString("name") ?: "",
            artwork,
            json.optInt("duration_ms"),
            json.optString("uri").ifEmpty { "spotify:track:$id" },
            json.optJSONObject("external_urls")?.optString("spotify") ?: "https://open.spotify.com/track/$id",
            json.optString("preview_url").takeIf { it.isNotEmpty() && it != "null" }
        )
    }

    private fun randomVerifier(): String {
        val characters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
        val random = SecureRandom()
        return (0 until 64).map { characters[random.nextInt(characters.length)] }.joinToString("")
    }

    private fun challenge(verifier: String): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(verifier.toByteArray())
        return Base64.encodeToString(digest, Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP)
    }

    companion object {
        const val REDIRECT_URI = "riff://callback"
        val SCOPES = listOf(
            "user-read-private",
            "user-top-read",
            "user-read-recently-played",
            "user-library-read",
            "user-read-playback-state",
            "user-modify-playback-state",
            "user-read-currently-playing"
        )
    }
}
