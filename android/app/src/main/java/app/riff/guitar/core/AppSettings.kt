package app.riff.guitar.core

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import app.riff.guitar.music.AccidentalPreference
import app.riff.guitar.music.NoteNaming
import app.riff.guitar.music.Notation
import app.riff.guitar.music.Tuning
import kotlin.properties.ReadWriteProperty
import kotlin.reflect.KProperty

enum class AppTab { DISCOVER, TUNER, CHORDS, METRONOME, SETTINGS }

enum class AppTheme(private val key: String) {
    BLACK("theme.midnight"),
    WHITE("theme.daylight"),
    MATERIAL_YOU("theme.materialYou");

    val title: String get() = key.loc()
    val subtitle: String get() = "$key.subtitle".loc()
    val isSupported: Boolean get() = this != MATERIAL_YOU || Build.VERSION.SDK_INT >= Build.VERSION_CODES.S

    companion object {
        fun from(name: String?): AppTheme {
            val theme = entries.firstOrNull { it.name == name } ?: BLACK
            return if (theme.isSupported) theme else BLACK
        }
    }
}

class AppSettings(context: Context) {
    private val prefs: SharedPreferences = context.getSharedPreferences("riff.settings", Context.MODE_PRIVATE)

    var onboarded: Boolean by stored(prefs.getBoolean("onboarded", false)) { putBoolean("onboarded", it) }

    var language: AppLanguage by stored(AppLanguage.from(prefs.getString("language", null)), { Localizer.apply(it) }) {
        putString("language", it.code)
    }

    var theme: AppTheme by stored(AppTheme.from(prefs.getString("theme", null))) { putString("theme", it.name) }

    var noteNaming: NoteNaming by stored(
        NoteNaming.entries.firstOrNull { it.name == prefs.getString("naming", null) } ?: NoteNaming.ENGLISH,
        { Notation.naming = it }
    ) { putString("naming", it.name) }

    var accidentals: AccidentalPreference by stored(
        AccidentalPreference.entries.firstOrNull { it.name == prefs.getString("accidentals", null) } ?: AccidentalPreference.AUTO,
        { Notation.accidentals = it }
    ) { putString("accidentals", it.name) }

    var leftHanded: Boolean by stored(prefs.getBoolean("leftHanded", false)) { putBoolean("leftHanded", it) }

    var referencePitch: Double by stored(prefs.getFloat("reference", 440f).toDouble()) { putFloat("reference", it.toFloat()) }

    var haptics: Boolean by stored(prefs.getBoolean("haptics", true)) { putBoolean("haptics", it) }

    var tunerTuningId: String by stored(prefs.getString("tuning", Tuning.STANDARD.id) ?: Tuning.STANDARD.id) { putString("tuning", it) }

    var metronomeTempo: Double by stored(prefs.getFloat("tempo", 100f).toDouble()) { putFloat("tempo", it.toFloat()) }

    var selectedTab by mutableStateOf(AppTab.DISCOVER)
    var onboardingStep by mutableIntStateOf(0)

    val tunerTuning: Tuning get() = Tuning.with(tunerTuningId)

    init {
        Notation.naming = noteNaming
        Notation.accidentals = accidentals
    }

    fun restartOnboarding() {
        onboardingStep = 0
        onboarded = false
    }

    private fun <T> stored(
        initial: T,
        onChange: (T) -> Unit = {},
        save: SharedPreferences.Editor.(T) -> Unit
    ): ReadWriteProperty<Any?, T> = object : ReadWriteProperty<Any?, T> {
        private val state = mutableStateOf(initial)

        override fun getValue(thisRef: Any?, property: KProperty<*>): T = state.value

        override fun setValue(thisRef: Any?, property: KProperty<*>, value: T) {
            onChange(value)
            state.value = value
            prefs.edit().apply { save(value) }.apply()
        }
    }
}
