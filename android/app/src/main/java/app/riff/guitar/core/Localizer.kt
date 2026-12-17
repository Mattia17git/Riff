package app.riff.guitar.core

import android.content.Context
import java.util.Locale

enum class AppLanguage(val code: String, val nativeName: String, val flag: String) {
    ENGLISH("en", "English", "🇬🇧"),
    ITALIAN("it", "Italiano", "🇮🇹"),
    SPANISH("es", "Español", "🇪🇸"),
    FRENCH("fr", "Français", "🇫🇷"),
    GERMAN("de", "Deutsch", "🇩🇪"),
    PORTUGUESE("pt", "Português", "🇧🇷"),
    RUSSIAN("ru", "Русский", "🇷🇺"),
    CHINESE("zh-Hans", "简体中文", "🇨🇳"),
    JAPANESE("ja", "日本語", "🇯🇵"),
    KOREAN("ko", "한국어", "🇰🇷"),
    HINDI("hi", "हिन्दी", "🇮🇳"),
    ARABIC("ar", "العربية", "🇸🇦");

    val isRightToLeft: Boolean get() = this == ARABIC
    val locale: Locale get() = Locale.forLanguageTag(code)

    companion object {
        fun from(code: String?): AppLanguage = entries.firstOrNull { it.code == code } ?: ENGLISH
    }
}

object Localizer {
    private var context: Context? = null
    private var strings: Map<String, String> = emptyMap()
    private var fallback: Map<String, String> = emptyMap()
    private val pattern = Regex("^\"((?:[^\"\\\\]|\\\\.)+)\"\\s*=\\s*\"((?:[^\"\\\\]|\\\\.)*)\";\\s*$")

    var locale: Locale = Locale.ENGLISH
        private set

    fun init(context: Context, language: AppLanguage) {
        this.context = context.applicationContext
        fallback = load("en")
        apply(language)
    }

    fun apply(language: AppLanguage) {
        strings = if (language == AppLanguage.ENGLISH) fallback else load(language.code)
        locale = language.locale
    }

    fun string(key: String): String = strings[key] ?: fallback[key] ?: key

    fun format(key: String, vararg arguments: Any): String =
        String.format(locale, string(key).replace("%@", "%s"), *arguments)

    private fun load(code: String): Map<String, String> {
        val context = context ?: return emptyMap()
        return try {
            context.assets.open("$code.lproj/Localizable.strings").bufferedReader(Charsets.UTF_8).useLines { lines ->
                lines.mapNotNull { pattern.find(it.trim()) }
                    .associate { match -> unescape(match.groupValues[1]) to unescape(match.groupValues[2]) }
            }
        } catch (error: Exception) {
            emptyMap()
        }
    }

    private fun unescape(text: String): String =
        text.replace("\\\"", "\"").replace("\\n", "\n").replace("\\\\", "\\")
}

fun String.loc(): String = Localizer.string(this)

fun String.locf(vararg arguments: Any): String = Localizer.format(this, *arguments)
