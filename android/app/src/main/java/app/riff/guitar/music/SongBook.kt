package app.riff.guitar.music

import android.content.Context
import app.riff.guitar.audio.ChordSection
import app.riff.guitar.audio.SongAnalysis
import app.riff.guitar.services.TextMatching
import app.riff.guitar.services.Track
import org.json.JSONArray

data class SongSheet(
    val title: String,
    val artist: String,
    val capo: Int,
    val tempo: Double,
    val key: MusicalKey,
    val sections: List<ChordSection>
) {
    val searchQuery: String get() = "$title $artist"

    val analysis: SongAnalysis
        get() {
            val sounding = sections.map { section -> ChordSection(section.name, section.chords.map { it.transposed(capo) }) }
            val chords = Arranger.uniqueOrdered(sounding.flatMap { it.chords })
            return SongAnalysis(key, tempo, emptyList(), chords, 0.0, sounding, true, capo)
        }
}

object SongBook {
    var sheets: List<SongSheet> = emptyList()
        private set

    fun load(context: Context) {
        sheets = try {
            val text = context.assets.open("songbook.json").bufferedReader().use { it.readText() }
            val array = JSONArray(text)
            (0 until array.length()).mapNotNull { index ->
                val entry = array.getJSONObject(index)
                val key = parseKey(entry.getString("key")) ?: return@mapNotNull null
                val sectionArray = entry.getJSONArray("sections")
                val sections = (0 until sectionArray.length()).map { position ->
                    val section = sectionArray.getJSONObject(position)
                    ChordSection(
                        section.getString("name"),
                        section.getString("chords").split(" ").filter { it.isNotBlank() }.mapNotNull { parse(it) }
                    )
                }
                SongSheet(entry.getString("title"), entry.getString("artist"), entry.getInt("capo"), entry.getDouble("tempo"), key, sections)
            }
        } catch (error: Exception) {
            emptyList()
        }
    }

    fun match(track: Track): SongSheet? {
        val title = TextMatching.normalize(track.title)
        val artist = TextMatching.normalize(track.artist)
        return sheets.firstOrNull {
            TextMatching.normalize(it.title) == title && artist.contains(TextMatching.normalize(it.artist))
        }
    }

    fun parse(symbol: String): Chord? {
        val names = mapOf('C' to 0, 'D' to 2, 'E' to 4, 'F' to 5, 'G' to 7, 'A' to 9, 'B' to 11)
        val base = names[symbol.firstOrNull() ?: return null] ?: return null
        var rest = symbol.drop(1)
        var root = base
        if (rest.startsWith("#")) {
            root += 1
            rest = rest.drop(1)
        } else if (rest.startsWith("b")) {
            root -= 1
            rest = rest.drop(1)
        }
        val quality = when (rest) {
            "" -> ChordQuality.MAJOR
            "m" -> ChordQuality.MINOR
            "7" -> ChordQuality.DOMINANT7
            "maj7" -> ChordQuality.MAJOR7
            "m7" -> ChordQuality.MINOR7
            "sus2" -> ChordQuality.SUS2
            "sus4" -> ChordQuality.SUS4
            "dim" -> ChordQuality.DIMINISHED
            "aug" -> ChordQuality.AUGMENTED
            "5" -> ChordQuality.POWER
            else -> return null
        }
        return Chord.of(root, quality)
    }

    private fun parseKey(text: String): MusicalKey? {
        val minor = text.endsWith("m")
        val chord = parse(if (minor) text.dropLast(1) else text) ?: return null
        return MusicalKey(chord.root, minor)
    }
}
