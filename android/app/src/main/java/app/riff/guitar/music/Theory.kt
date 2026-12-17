package app.riff.guitar.music

import app.riff.guitar.core.loc
import app.riff.guitar.core.locf

data class Tuning(val id: String, val notes: List<Int>) {
    val name: String get() = "tuning.$id".loc()

    val usesFlats: Boolean
        get() = notes.any { Notation.pitchClass(it) in listOf(1, 3, 6, 8, 10) } && id != "openD" && id != "openE"

    fun noteName(string: Int): String = Notation.name(notes[string], usesFlats)

    val summary: String get() = notes.joinToString(" ") { Notation.name(it, usesFlats) }

    companion object {
        val STANDARD = Tuning("standard", listOf(40, 45, 50, 55, 59, 64))
        val HALF_STEP_DOWN = Tuning("halfStepDown", listOf(39, 44, 49, 54, 58, 63))
        val FULL_STEP_DOWN = Tuning("fullStepDown", listOf(38, 43, 48, 53, 57, 62))
        val DROP_D = Tuning("dropD", listOf(38, 45, 50, 55, 59, 64))
        val DROP_C = Tuning("dropC", listOf(36, 43, 48, 53, 57, 62))
        val OPEN_G = Tuning("openG", listOf(38, 43, 50, 55, 59, 62))
        val OPEN_D = Tuning("openD", listOf(38, 45, 50, 54, 57, 62))
        val OPEN_E = Tuning("openE", listOf(40, 47, 52, 56, 59, 64))
        val OPEN_C = Tuning("openC", listOf(36, 43, 48, 55, 60, 64))
        val DADGAD = Tuning("dadgad", listOf(38, 45, 50, 55, 57, 62))

        val all = listOf(STANDARD, HALF_STEP_DOWN, FULL_STEP_DOWN, DROP_D, DROP_C, OPEN_G, OPEN_D, OPEN_E, OPEN_C, DADGAD)

        fun with(id: String): Tuning = all.firstOrNull { it.id == id } ?: STANDARD
    }
}

data class MusicalKey(val tonic: Int, val isMinor: Boolean) {
    val prefersFlats: Boolean
        get() = if (isMinor) tonic in listOf(2, 7, 0, 5, 10, 3) else tonic in listOf(5, 10, 3, 8, 1, 6)

    val name: String
        get() = Notation.name(tonic, prefersFlats) + " " + (if (isMinor) "key.minor" else "key.major").loc()

    val shortName: String get() = Notation.name(tonic, prefersFlats) + if (isMinor) "m" else ""

    val diatonicChords: List<Chord>
        get() {
            val steps = if (isMinor) {
                listOf(0 to ChordQuality.MINOR, 3 to ChordQuality.MAJOR, 5 to ChordQuality.MINOR, 7 to ChordQuality.MINOR, 7 to ChordQuality.MAJOR, 8 to ChordQuality.MAJOR, 10 to ChordQuality.MAJOR)
            } else {
                listOf(0 to ChordQuality.MAJOR, 2 to ChordQuality.MINOR, 4 to ChordQuality.MINOR, 5 to ChordQuality.MAJOR, 7 to ChordQuality.MAJOR, 9 to ChordQuality.MINOR)
            }
            return steps.map { Chord.of(tonic + it.first, it.second) }
        }

    fun transposed(by: Int): MusicalKey = MusicalKey(Notation.pitchClass(tonic + by), isMinor)
}

enum class ScaleType(private val key: String, val intervals: List<Int>) {
    MINOR_PENTATONIC("minorPentatonic", listOf(0, 3, 5, 7, 10)),
    MAJOR_PENTATONIC("majorPentatonic", listOf(0, 2, 4, 7, 9)),
    BLUES("blues", listOf(0, 3, 5, 6, 7, 10)),
    MAJOR("major", listOf(0, 2, 4, 5, 7, 9, 11)),
    NATURAL_MINOR("naturalMinor", listOf(0, 2, 3, 5, 7, 8, 10));

    val title: String get() = "scale.$key".loc()

    fun pitchClasses(root: Int): Set<Int> = intervals.map { Notation.pitchClass(root + it) }.toSet()
}

enum class Stroke { DOWN, UP, REST }

data class StrumPattern(val id: String, val strokes: List<Stroke>) {
    val title: String get() = "strum.$id".loc()

    companion object {
        private val D = Stroke.DOWN
        private val U = Stroke.UP
        private val R = Stroke.REST
        val FOLK = StrumPattern("folk", listOf(D, R, D, U, R, U, D, U))
        val EIGHTHS = StrumPattern("eighths", listOf(D, U, D, U, D, U, D, U))
        val BALLAD = StrumPattern("ballad", listOf(D, R, R, R, D, R, D, U))
        val ROCK = StrumPattern("rock", listOf(D, D, D, D, D, D, D, D))
        val QUARTERS = StrumPattern("quarters", listOf(D, R, D, R, D, R, D, R))
        val OFFBEAT = StrumPattern("offbeat", listOf(R, U, R, U, R, U, R, U))

        fun recommended(tempo: Double, powerChords: Boolean): List<StrumPattern> = when {
            powerChords -> listOf(ROCK, EIGHTHS, QUARTERS)
            tempo > 0 && tempo < 85 -> listOf(BALLAD, FOLK, QUARTERS)
            tempo >= 140 -> listOf(QUARTERS, ROCK, OFFBEAT)
            else -> listOf(FOLK, EIGHTHS, OFFBEAT)
        }
    }
}

enum class OptionKind(val key: String) { RECORDED("recorded"), EASIEST("easiest"), ORIGINAL("original"), DOWN_TUNED("downTuned"), POWER_CHORDS("powerChords") }

data class PlayingOption(
    val kind: OptionKind,
    val tuning: Tuning,
    val capo: Int,
    val shapes: List<Chord>,
    val difficulty: Double
) {
    val id: String get() = "${kind.key}-${tuning.id}-$capo"

    val title: String get() = "way.${kind.key}".loc()

    val level: String
        get() = when {
            difficulty < 1.45 -> "level.beginner".loc()
            difficulty < 2.4 -> "level.intermediate".loc()
            else -> "level.advanced".loc()
        }

    val levelValue: Float get() = ((difficulty - 0.8) / 2.6).coerceIn(0.15, 1.0).toFloat()

    val shapeOffset: Int get() = if (kind == OptionKind.DOWN_TUNED) 1 else -capo

    fun shape(chord: Chord): Chord =
        if (kind == OptionKind.POWER_CHORDS) Chord(chord.root, ChordQuality.POWER) else chord.transposed(shapeOffset)

    val setupSummary: String
        get() {
            val capoText = if (capo > 0) "song.capo.fret".locf(capo) else "song.capo.none".loc()
            return "${tuning.name} · $capoText"
        }
}

object Arranger {
    fun options(chords: List<Chord>, key: MusicalKey, preferredCapo: Int = 0): List<PlayingOption> {
        if (chords.isEmpty()) return emptyList()

        val originalScore = score(chords)
        var bestCapo = 0
        var bestScore = originalScore
        for (capo in 1..7) {
            val candidate = score(chords.map { it.transposed(-capo) }) + capo * 0.04
            if (candidate < bestScore - 0.05) {
                bestScore = candidate
                bestCapo = capo
            }
        }

        val options = mutableListOf<PlayingOption>()
        if (preferredCapo > 0) {
            val shapes = chords.map { it.transposed(-preferredCapo) }
            options.add(PlayingOption(OptionKind.RECORDED, Tuning.STANDARD, preferredCapo, shapes, score(shapes)))
        }
        options.add(PlayingOption(OptionKind.ORIGINAL, Tuning.STANDARD, 0, chords, originalScore))
        if (bestCapo != 0 && bestCapo != preferredCapo) {
            val shapes = chords.map { it.transposed(-bestCapo) }
            options.add(PlayingOption(OptionKind.EASIEST, Tuning.STANDARD, bestCapo, shapes, score(shapes)))
        }

        val downShapes = chords.map { it.transposed(1) }
        val downScore = score(downShapes)
        if (downScore < originalScore - 0.3 || (key.prefersFlats && downScore <= originalScore)) {
            options.add(PlayingOption(OptionKind.DOWN_TUNED, Tuning.HALF_STEP_DOWN, 0, downShapes, downScore))
        }

        val power = uniqueOrdered(chords.map { Chord(it.root, ChordQuality.POWER) })
        val powerTuning = if (key.tonic == 2 && power.any { it.root == 2 }) Tuning.DROP_D else Tuning.STANDARD
        options.add(PlayingOption(OptionKind.POWER_CHORDS, powerTuning, 0, power, score(power)))
        return options
    }

    fun score(shapes: List<Chord>): Double {
        if (shapes.isEmpty()) return 0.0
        val values = shapes.map { ChordLibrary.difficulty(it) }
        return values.average() + values.count { it >= 3 } * 0.35
    }

    fun uniqueOrdered(chords: List<Chord>): List<Chord> = chords.distinct()
}
