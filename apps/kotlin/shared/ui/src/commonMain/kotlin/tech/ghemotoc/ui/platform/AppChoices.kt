/*
 * The look and the language picked for the app on this phone (S1-E16-22; boards J05 and J06).
 * Who calls it: Settings › Appearance and Settings › Language.
 * What it calls next: androidMain and iosMain. Android opens the app's window again in the new look
 * or language; the iPhone changes its look in place and has its own page for an app's language.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** Day, night, or whatever the phone does. @property key how it is kept; never change one. */
enum class LookChoice(val key: String?) {
    /** Day by day and night at night, with the phone. */
    SameAsPhone(null),

    /** The day look always. */
    Day("day"),

    /** The night look always. */
    Night("night"),
    ;

    companion object {
        /** The choice kept as [key]; the phone's own for none, or for a word from another version. */
        fun of(key: String?): LookChoice = entries.firstOrNull { it.key == key } ?: SameAsPhone
    }
}

/** What was picked, and picking something else. Every change shows at once. */
interface AppChoices {
    /** The look in use. */
    val look: LookChoice

    /** The language picked here, such as "ro", or null for the phone's. Always null on an iPhone. */
    val language: String?

    /** The app's language when it follows the phone (appLanguageFor() in :shared:core). */
    val phoneLanguage: String

    /** Changes the look. */
    fun pickLook(look: LookChoice)

    /** Changes the language; null goes back to the phone's. An iPhone opens its page for the app instead. */
    fun pickLanguage(language: String?)
}

/** This phone's choices. */
@Composable
expect fun rememberAppChoices(): AppChoices
