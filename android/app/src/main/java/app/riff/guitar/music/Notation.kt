package app.riff.guitar.music

import app.riff.guitar.core.loc
import kotlin.math.log2
import kotlin.math.pow

enum class NoteNaming(val sample: String) {
    ENGLISH("C D E"),
    SOLFEGE("Do Re Mi")
}

enum class AccidentalPreference(private val key: String) {
    AUTO("auto"),
    SHARPS("sharps"),
    FLATS("flats");

    val title: String get() = "accidentals.$key".loc()
}

object Notation {
    var naming: NoteNaming = NoteNaming.ENGLISH
    var accidentals: AccidentalPreference = AccidentalPreference.AUTO

    private val englishSharps = listOf("C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B")
    private val englishFlats = listOf("C", "D♭", "D", "E♭", "E", "F", "G♭", "G", "A♭", "A", "B♭", "B")
    private val englishCommon = listOf("C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B")
    private val solfegeSharps = listOf("Do", "Do♯", "Re", "Re♯", "Mi", "Fa", "Fa♯", "Sol", "Sol♯", "La", "La♯", "Si")
    private val solfegeFlats = listOf("Do", "Re♭", "Re", "Mi♭", "Mi", "Fa", "Sol♭", "Sol", "La♭", "La", "Si♭", "Si")
    private val solfegeCommon = listOf("Do", "Do♯", "Re", "Mi♭", "Mi", "Fa", "Fa♯", "Sol", "La♭", "La", "Si♭", "Si")
    private val intervals = listOf("R", "♭2", "2", "♭3", "3", "4", "♭5", "5", "♯5", "6", "♭7", "7")

    fun pitchClass(value: Int): Int = ((value % 12) + 12) % 12

    fun name(pitchClass: Int, preferFlats: Boolean? = null): String {
        val index = pitchClass(pitchClass)
        val flats = when (accidentals) {
            AccidentalPreference.SHARPS -> false
            AccidentalPreference.FLATS -> true
            AccidentalPreference.AUTO -> preferFlats
        }
        return when (naming) {
            NoteNaming.ENGLISH -> when (flats) {
                true -> englishFlats[index]
                false -> englishSharps[index]
                null -> englishCommon[index]
            }
            NoteNaming.SOLFEGE -> when (flats) {
                true -> solfegeFlats[index]
                false -> solfegeSharps[index]
                null -> solfegeCommon[index]
            }
        }
    }

    fun intervalName(semitones: Int): String = intervals[pitchClass(semitones)]
}

object Pitch {
    fun frequency(midi: Double, reference: Double): Double = reference * 2.0.pow((midi - 69) / 12)

    fun cents(frequency: Double, target: Double): Double = 1200 * log2(frequency / target)
}
