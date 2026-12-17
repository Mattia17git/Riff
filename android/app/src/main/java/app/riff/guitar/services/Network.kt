package app.riff.guitar.services

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.text.Normalizer
import java.util.UUID

object Http {
    data class Response(val status: Int, val body: String)

    suspend fun request(
        url: String,
        method: String = "GET",
        headers: Map<String, String> = emptyMap(),
        body: String? = null,
        contentType: String? = null
    ): Response = withContext(Dispatchers.IO) {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.requestMethod = method
            connection.connectTimeout = 15_000
            connection.readTimeout = 20_000
            connection.setRequestProperty("User-Agent", "Riff/1.0 (Android)")
            headers.forEach { (name, value) -> connection.setRequestProperty(name, value) }
            if (body != null) {
                connection.doOutput = true
                if (contentType != null) connection.setRequestProperty("Content-Type", contentType)
                connection.outputStream.use { it.write(body.toByteArray()) }
            } else if (method == "PUT" || method == "POST") {
                connection.doOutput = true
                connection.setFixedLengthStreamingMode(0)
                connection.outputStream.close()
            }
            val status = connection.responseCode
            val stream = if (status in 200..399) connection.inputStream else connection.errorStream
            Response(status, stream?.bufferedReader()?.use { it.readText() } ?: "")
        } finally {
            connection.disconnect()
        }
    }

    suspend fun download(url: String, directory: File): File = withContext(Dispatchers.IO) {
        val target = File(directory, UUID.randomUUID().toString() + ".m4a")
        URL(url).openStream().use { input -> target.outputStream().use { input.copyTo(it) } }
        target
    }

    fun encode(value: String): String = URLEncoder.encode(value, "UTF-8").replace("+", "%20")
}

data class Track(
    val id: String,
    val title: String,
    val artist: String,
    val album: String,
    val artworkUrl: String?,
    val durationMs: Int,
    val spotifyUri: String?,
    val spotifyUrl: String?,
    val previewUrl: String?
) {
    val primaryArtist: String get() = artist.split(", ").firstOrNull() ?: artist

    val durationText: String
        get() {
            val seconds = durationMs / 1000
            return "%d:%02d".format(seconds / 60, seconds % 60)
        }

    val spotifyId: String? get() = spotifyUri?.takeIf { it.startsWith("spotify:track:") }?.removePrefix("spotify:track:")

    val spotifySearchUrl: String
        get() = "https://open.spotify.com/search/" + Http.encode("$primaryArtist ${TextMatching.cleanTitle(title)}")

    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("title", title)
        put("artist", artist)
        put("album", album)
        put("artworkUrl", artworkUrl ?: "")
        put("durationMs", durationMs)
        put("spotifyUri", spotifyUri ?: "")
        put("spotifyUrl", spotifyUrl ?: "")
        put("previewUrl", previewUrl ?: "")
    }

    companion object {
        fun fromJson(json: JSONObject): Track = Track(
            json.optString("id"),
            json.optString("title"),
            json.optString("artist"),
            json.optString("album"),
            json.optString("artworkUrl").ifEmpty { null },
            json.optInt("durationMs"),
            json.optString("spotifyUri").ifEmpty { null },
            json.optString("spotifyUrl").ifEmpty { null },
            json.optString("previewUrl").ifEmpty { null }
        )
    }
}

object TextMatching {
    private val brackets = Regex("\\s*[(\\[].*?[)\\]]")

    fun cleanTitle(title: String): String {
        var value = title.replace(brackets, "")
        val dash = value.indexOf(" - ")
        if (dash >= 0) value = value.substring(0, dash)
        return value.trim()
    }

    fun words(text: String): String {
        val folded = Normalizer.normalize(text.lowercase(), Normalizer.Form.NFD).replace(Regex("\\p{Mn}+"), "")
        val mapped = folded.map { if (it.isLetterOrDigit()) it else ' ' }.joinToString("")
        return " " + mapped.split(" ").filter { it.isNotEmpty() }.joinToString(" ") + " "
    }

    fun normalize(text: String): String = words(cleanTitle(text)).trim()
}

data class LyricLine(val id: Int, val time: Double?, val text: String)

data class Lyrics(val lines: List<LyricLine>, val isSynced: Boolean, val isInstrumental: Boolean)

object CatalogService {
    private val alternateVersions = listOf(
        "karaoke", "instrumental", "tribute", "cover", "covers", "originally performed", "made famous",
        "in the style of", "lullaby", "8 bit", "piano version", "backing track", "remix", "live",
        "acoustic", "sped up", "slowed", "nightcore", "workout", "cover version"
    )

    suspend fun search(term: String, limit: Int = 25): List<Track> = items(term, limit).mapNotNull { item ->
        val id = item.optLong("trackId", 0)
        val title = item.optString("trackName")
        if (id == 0L || title.isEmpty()) return@mapNotNull null
        Track(
            "catalog:$id",
            title,
            item.optString("artistName"),
            item.optString("collectionName"),
            item.optString("artworkUrl100").ifEmpty { null }?.replace("100x100bb", "600x600bb"),
            item.optInt("trackTimeMillis"),
            null,
            null,
            item.optString("previewUrl").ifEmpty { null }
        )
    }

    suspend fun previewUrl(track: Track): String? {
        track.previewUrl?.let { return it }
        val results = try {
            items("${track.primaryArtist} ${TextMatching.cleanTitle(track.title)}", 25)
        } catch (error: Exception) {
            return null
        }
        val title = TextMatching.normalize(track.title)
        val artist = TextMatching.normalize(track.primaryArtist)
        val wanted = TextMatching.words("${track.title} ${track.album}")
        var best: Pair<Double, String>? = null
        for (item in results) {
            val preview = item.optString("previewUrl").ifEmpty { null } ?: continue
            val described = TextMatching.words(listOf("trackName", "collectionName", "artistName").joinToString(" ") { item.optString(it) })
            if (alternateVersions.any { described.contains(" $it ") && !wanted.contains(" $it ") }) continue
            val itemTitle = TextMatching.normalize(item.optString("trackName"))
            val itemArtist = TextMatching.normalize(item.optString("artistName"))
            var score = when {
                itemTitle == title -> 3.0
                itemTitle.isNotEmpty() && (itemTitle.contains(title) || title.contains(itemTitle)) -> 1.5
                else -> continue
            }
            score += when {
                itemArtist == artist -> 3.0
                itemArtist.isNotEmpty() && (itemArtist.contains(artist) || artist.contains(itemArtist)) -> 2.0
                else -> continue
            }
            val millis = item.optInt("trackTimeMillis")
            if (millis > 0 && track.durationMs > 0) {
                val difference = kotlin.math.abs(millis - track.durationMs)
                if (difference < 4000) score += 1.5 else if (difference > 20000) score -= 2.0
            }
            if (score >= 4 && score > (best?.first ?: 0.0)) best = score to preview
        }
        return best?.second
    }

    private suspend fun items(term: String, limit: Int): List<JSONObject> {
        val url = "https://itunes.apple.com/search?term=${Http.encode(term)}&media=music&entity=song&limit=$limit"
        val response = Http.request(url)
        if (response.status != 200) throw IllegalStateException("Search failed")
        val results = JSONObject(response.body).optJSONArray("results") ?: JSONArray()
        return (0 until results.length()).map { results.getJSONObject(it) }
    }
}

object LyricsService {
    suspend fun lyrics(track: Track): Lyrics? {
        var url = "https://lrclib.net/api/get?artist_name=${Http.encode(track.primaryArtist)}&track_name=${Http.encode(TextMatching.cleanTitle(track.title))}"
        if (track.album.isNotEmpty()) url += "&album_name=${Http.encode(track.album)}"
        if (track.durationMs > 0) url += "&duration=${track.durationMs / 1000}"
        val direct = Http.request(url)
        if (direct.status == 200) parse(JSONObject(direct.body))?.let { return it }

        val search = Http.request("https://lrclib.net/api/search?track_name=${Http.encode(TextMatching.cleanTitle(track.title))}&artist_name=${Http.encode(track.primaryArtist)}")
        if (search.status != 200) return null
        val records = JSONArray(search.body)
        val all = (0 until records.length()).map { records.getJSONObject(it) }
        val preferred = all.firstOrNull { it.optString("syncedLyrics").isNotEmpty() && it.optString("syncedLyrics") != "null" }
            ?: all.firstOrNull { it.optString("plainLyrics").isNotEmpty() && it.optString("plainLyrics") != "null" }
            ?: return null
        return parse(preferred)
    }

    private fun parse(record: JSONObject): Lyrics? {
        if (record.optBoolean("instrumental")) return Lyrics(emptyList(), isSynced = false, isInstrumental = true)
        val synced = if (record.isNull("syncedLyrics")) "" else record.optString("syncedLyrics")
        if (synced.isNotEmpty()) {
            val lines = parseSynced(synced)
            if (lines.isNotEmpty()) return Lyrics(lines, isSynced = true, isInstrumental = false)
        }
        val plain = if (record.isNull("plainLyrics")) "" else record.optString("plainLyrics")
        if (plain.isNotEmpty()) {
            return Lyrics(plain.lines().mapIndexed { index, text -> LyricLine(index, null, text.trim()) }, isSynced = false, isInstrumental = false)
        }
        return null
    }

    private fun parseSynced(text: String): List<LyricLine> {
        val entries = ArrayList<Pair<Double, String>>()
        for (raw in text.lines()) {
            var line = raw
            val times = ArrayList<Double>()
            while (line.startsWith("[") && line.contains("]")) {
                val close = line.indexOf(']')
                val parts = line.substring(1, close).split(":")
                val minutes = parts.getOrNull(0)?.toDoubleOrNull()
                val seconds = parts.getOrNull(1)?.toDoubleOrNull()
                if (parts.size == 2 && minutes != null && seconds != null) times.add(minutes * 60 + seconds)
                line = line.substring(close + 1)
            }
            val content = line.trim()
            times.forEach { entries.add(it to content) }
        }
        return entries.sortedBy { it.first }.mapIndexed { index, entry -> LyricLine(index, entry.first, entry.second) }
    }
}
