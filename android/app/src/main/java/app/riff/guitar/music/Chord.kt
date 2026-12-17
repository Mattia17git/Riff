package app.riff.guitar.music

import app.riff.guitar.core.loc

enum class ChordQuality(val suffix: String, val intervals: List<Int>) {
    MAJOR("", listOf(0, 4, 7)),
    MINOR("m", listOf(0, 3, 7)),
    DOMINANT7("7", listOf(0, 4, 7, 10)),
    MAJOR7("maj7", listOf(0, 4, 7, 11)),
    MINOR7("m7", listOf(0, 3, 7, 10)),
    SUS2("sus2", listOf(0, 2, 7)),
    SUS4("sus4", listOf(0, 5, 7)),
    DIMINISHED("dim", listOf(0, 3, 6)),
    AUGMENTED("aug", listOf(0, 4, 8)),
    POWER("5", listOf(0, 7));

    val label: String
        get() = when (this) {
            MAJOR -> "quality.major".loc()
            MINOR -> "quality.minor".loc()
            else -> suffix
        }
}

data class Chord(val root: Int, val quality: ChordQuality) {
    val id: String get() = "$root-${quality.name}"

    fun transposed(by: Int): Chord = of(root + by, quality)

    fun name(preferFlats: Boolean? = null): String = Notation.name(root, preferFlats) + quality.suffix

    val pitchClasses: List<Int> get() = quality.intervals.map { Notation.pitchClass(root + it) }

    companion object {
        fun of(root: Int, quality: ChordQuality): Chord = Chord(Notation.pitchClass(root), quality)
    }
}

data class ChordVoicing(
    val frets: List<Int>,
    val fingers: List<Int>,
    val barre: Barre?,
    val difficulty: Double
) {
    data class Barre(val fret: Int, val fromString: Int, val toString: Int)

    val baseFret: Int
        get() {
            val pressed = frets.filter { it > 0 }
            val highest = pressed.maxOrNull() ?: return 1
            val lowest = pressed.minOrNull() ?: return 1
            return if (highest <= 4) 1 else lowest
        }

    fun midiNotes(tuning: List<Int>): List<Int> =
        frets.zip(tuning).mapNotNull { (fret, open) -> if (fret < 0) null else open + fret }
}

object ChordLibrary {
    private class OpenShape(val root: Int, val quality: ChordQuality, val frets: List<Int>, val fingers: List<Int>, val difficulty: Double)

    private class MovableShape(val quality: ChordQuality, val stringRoot: Int, val offsets: List<Int?>, val fingers: List<Int>, val barreFrom: Int?)

    private val openShapes = listOf(
        OpenShape(0, ChordQuality.MAJOR, listOf(-1, 3, 2, 0, 1, 0), listOf(0, 3, 2, 0, 1, 0), 1.0),
        OpenShape(2, ChordQuality.MAJOR, listOf(-1, -1, 0, 2, 3, 2), listOf(0, 0, 0, 1, 3, 2), 1.0),
        OpenShape(7, ChordQuality.MAJOR, listOf(3, 2, 0, 0, 0, 3), listOf(2, 1, 0, 0, 0, 3), 1.0),
        OpenShape(5, ChordQuality.MAJOR, listOf(-1, -1, 3, 2, 1, 1), listOf(0, 0, 3, 2, 1, 1), 2.0),
        OpenShape(2, ChordQuality.MINOR, listOf(-1, -1, 0, 2, 3, 1), listOf(0, 0, 0, 2, 3, 1), 1.0),
        OpenShape(0, ChordQuality.DOMINANT7, listOf(-1, 3, 2, 3, 1, 0), listOf(0, 3, 2, 4, 1, 0), 1.5),
        OpenShape(2, ChordQuality.DOMINANT7, listOf(-1, -1, 0, 2, 1, 2), listOf(0, 0, 0, 2, 1, 3), 1.0),
        OpenShape(7, ChordQuality.DOMINANT7, listOf(3, 2, 0, 0, 0, 1), listOf(3, 2, 0, 0, 0, 1), 1.0),
        OpenShape(11, ChordQuality.DOMINANT7, listOf(-1, 2, 1, 2, 0, 2), listOf(0, 2, 1, 3, 0, 4), 1.5),
        OpenShape(0, ChordQuality.MAJOR7, listOf(-1, 3, 2, 0, 0, 0), listOf(0, 3, 2, 0, 0, 0), 1.0),
        OpenShape(2, ChordQuality.MAJOR7, listOf(-1, -1, 0, 2, 2, 2), listOf(0, 0, 0, 1, 1, 1), 1.0),
        OpenShape(5, ChordQuality.MAJOR7, listOf(-1, -1, 3, 2, 1, 0), listOf(0, 0, 3, 2, 1, 0), 1.0),
        OpenShape(7, ChordQuality.MAJOR7, listOf(3, 2, 0, 0, 0, 2), listOf(3, 2, 0, 0, 0, 1), 1.0),
        OpenShape(2, ChordQuality.MINOR7, listOf(-1, -1, 0, 2, 1, 1), listOf(0, 0, 0, 2, 1, 1), 1.0),
        OpenShape(11, ChordQuality.MINOR7, listOf(-1, 2, 0, 2, 0, 2), listOf(0, 1, 0, 2, 0, 3), 1.5),
        OpenShape(2, ChordQuality.SUS2, listOf(-1, -1, 0, 2, 3, 0), listOf(0, 0, 0, 1, 3, 0), 1.0),
        OpenShape(0, ChordQuality.SUS2, listOf(-1, 3, 0, 0, 3, 3), listOf(0, 1, 0, 0, 3, 4), 1.5),
        OpenShape(2, ChordQuality.SUS4, listOf(-1, -1, 0, 2, 3, 3), listOf(0, 0, 0, 1, 2, 3), 1.0),
        OpenShape(7, ChordQuality.SUS4, listOf(3, 3, 0, 0, 1, 3), listOf(2, 3, 0, 0, 1, 4), 1.5)
    )

    private val movableShapes = listOf(
        MovableShape(ChordQuality.MAJOR, 4, listOf(0, 2, 2, 1, 0, 0), listOf(1, 3, 4, 2, 1, 1), 0),
        MovableShape(ChordQuality.MINOR, 4, listOf(0, 2, 2, 0, 0, 0), listOf(1, 3, 4, 1, 1, 1), 0),
        MovableShape(ChordQuality.DOMINANT7, 4, listOf(0, 2, 0, 1, 0, 0), listOf(1, 3, 1, 2, 1, 1), 0),
        MovableShape(ChordQuality.MAJOR7, 4, listOf(0, 2, 1, 1, 0, 0), listOf(1, 4, 2, 3, 1, 1), 0),
        MovableShape(ChordQuality.MINOR7, 4, listOf(0, 2, 0, 0, 0, 0), listOf(1, 3, 1, 1, 1, 1), 0),
        MovableShape(ChordQuality.SUS4, 4, listOf(0, 2, 2, 2, 0, 0), listOf(1, 2, 3, 4, 1, 1), 0),
        MovableShape(ChordQuality.DIMINISHED, 4, listOf(0, 1, 2, 0, null, null), listOf(1, 2, 3, 1, 0, 0), null),
        MovableShape(ChordQuality.AUGMENTED, 4, listOf(0, null, 2, 1, 1, null), listOf(1, 0, 4, 2, 3, 0), null),
        MovableShape(ChordQuality.POWER, 4, listOf(0, 2, 2, null, null, null), listOf(1, 3, 4, 0, 0, 0), null),
        MovableShape(ChordQuality.MAJOR, 9, listOf(null, 0, 2, 2, 2, 0), listOf(0, 1, 2, 3, 4, 1), 1),
        MovableShape(ChordQuality.MINOR, 9, listOf(null, 0, 2, 2, 1, 0), listOf(0, 1, 3, 4, 2, 1), 1),
        MovableShape(ChordQuality.DOMINANT7, 9, listOf(null, 0, 2, 0, 2, 0), listOf(0, 1, 3, 1, 4, 1), 1),
        MovableShape(ChordQuality.MAJOR7, 9, listOf(null, 0, 2, 1, 2, 0), listOf(0, 1, 3, 2, 4, 1), 1),
        MovableShape(ChordQuality.MINOR7, 9, listOf(null, 0, 2, 0, 1, 0), listOf(0, 1, 3, 1, 2, 1), 1),
        MovableShape(ChordQuality.SUS2, 9, listOf(null, 0, 2, 2, 0, 0), listOf(0, 1, 3, 4, 1, 1), 1),
        MovableShape(ChordQuality.SUS4, 9, listOf(null, 0, 2, 2, 3, 0), listOf(0, 1, 2, 3, 4, 1), 1),
        MovableShape(ChordQuality.DIMINISHED, 9, listOf(null, 0, 1, 2, 1, null), listOf(0, 1, 2, 4, 3, 0), null),
        MovableShape(ChordQuality.AUGMENTED, 9, listOf(null, 0, 3, 2, 2, null), listOf(0, 1, 4, 2, 3, 0), null),
        MovableShape(ChordQuality.POWER, 9, listOf(null, 0, 2, 2, null, null), listOf(0, 1, 3, 4, 0, 0), null)
    )

    private val cache = HashMap<Chord, List<ChordVoicing>>()

    @Synchronized
    fun voicings(chord: Chord): List<ChordVoicing> = cache.getOrPut(chord) {
        val result = mutableListOf<ChordVoicing>()
        openShapes.filter { it.root == chord.root && it.quality == chord.quality }.forEach {
            result.add(ChordVoicing(it.frets, it.fingers, null, it.difficulty))
        }
        movableShapes.filter { it.quality == chord.quality }.forEach { shape ->
            result.add(voicing(shape, Notation.pitchClass(chord.root - shape.stringRoot)))
        }
        result.distinctBy { it.frets }.sortedWith(compareBy<ChordVoicing> { it.difficulty }.thenBy { it.baseFret })
    }

    fun difficulty(chord: Chord): Double = voicings(chord).firstOrNull()?.difficulty ?: 3.0

    private fun voicing(shape: MovableShape, fret: Int): ChordVoicing {
        val frets = shape.offsets.map { offset -> if (offset == null) -1 else offset + fret }
        var fingers = frets.zip(shape.fingers).map { (value, finger) -> if (value <= 0) 0 else finger }
        if (fret == 0) {
            fingers = fingers.map { maxOf(0, it - 1) }
        }
        val barre = if (fret > 0 && shape.barreFrom != null) ChordVoicing.Barre(fret, shape.barreFrom, 5) else null
        val difficulty = when {
            fret == 0 -> if (shape.quality == ChordQuality.DIMINISHED || shape.quality == ChordQuality.AUGMENTED) 1.5 else 1.0
            barre != null -> if (fret >= 7) 3.3 else 3.0
            shape.quality == ChordQuality.POWER -> 1.5
            else -> 2.5
        }
        return ChordVoicing(frets, fingers, barre, difficulty)
    }
}
