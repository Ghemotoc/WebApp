/*
 * The look and language of the app on an Android phone (S1-E16-22). Android 12 and 13 brought ways
 * of their own, but the app runs from Android 8, so one way serves every version: the choice is kept
 * in the app's preferences and laid over the phone's settings when the window opens.
 * Who calls it: Settings › Appearance and Language, and MainActivity, which lays the choices on.
 * What it calls next: Android's SharedPreferences and Activity.recreate().
 */
package tech.ghemotoc.ui.platform

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import android.content.res.Configuration
import android.content.res.Resources
import android.os.LocaleList
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import java.util.Locale
import tech.ghemotoc.core.rules.appLanguageFor
import tech.ghemotoc.core.rules.languageCodeOf

private const val CHOICES_FILE = "app-choices"
private const val LOOK = "look"
private const val LANGUAGE = "language"

private fun Context.choices(): SharedPreferences = getSharedPreferences(CHOICES_FILE, Context.MODE_PRIVATE)

/** The phone's own languages, whatever the app was told. */
private val phoneLocales: LocaleList get() = Resources.getSystem().configuration.locales

/** The app's language on this phone when none was picked here. */
private val languageOfPhone: String
    get() = appLanguageFor(List(phoneLocales.size()) { phoneLocales[it].toLanguageTag() })

/**
 * The locale for [language]. It keeps the phone's country where the phone has that language, because
 * the country decides how a date is written. Texts, dates and screen readers all read the first one,
 * so a Finnish phone with Swedish second needs Swedish in front.
 */
private fun localeFor(language: String): Locale {
    val ofPhone = List(phoneLocales.size()) { phoneLocales[it] }
    val sameLanguage = ofPhone.firstOrNull { languageCodeOf(it.toLanguageTag()) == language }
    return Locale.Builder().setLanguage(language).setRegion(sameLanguage?.country.orEmpty()).build()
}

/**
 * The part of the phone's settings the app does differently, for Activity.applyOverrideConfiguration().
 * It also sets the language that dates and texts read: the one picked here, else the phone's first
 * language the app has, else English.
 */
fun appChoicesFor(context: Context): Configuration {
    val kept = context.choices()
    val language = kept.getString(LANGUAGE, null) ?: languageOfPhone
    val changes = Configuration()
    when (LookChoice.of(kept.getString(LOOK, null))) {
        LookChoice.SameAsPhone -> Unit
        LookChoice.Day -> changes.uiMode = Configuration.UI_MODE_NIGHT_NO
        LookChoice.Night -> changes.uiMode = Configuration.UI_MODE_NIGHT_YES
    }
    val locales = LocaleList(localeFor(language))
    LocaleList.setDefault(locales)
    changes.setLocales(locales)
    return changes
}

/** The choices kept in the app's preferences. */
private class AndroidAppChoices(private val context: Context) : AppChoices {
    private val kept = context.choices()

    override val look: LookChoice get() = LookChoice.of(kept.getString(LOOK, null))

    override val language: String? get() = kept.getString(LANGUAGE, null)

    override val phoneLanguage: String get() = languageOfPhone

    override fun pickLook(look: LookChoice) = keep(LOOK, look.key)

    override fun pickLanguage(language: String?) = keep(LANGUAGE, language)

    /** Keeps the choice, then opens the window again; the member stays on the same page. */
    private fun keep(name: String, value: String?) {
        if (kept.getString(name, null) == value) return
        kept.edit().putString(name, value).apply()
        context.activity()?.recreate()
    }
}

/** The window this context belongs to. */
private tailrec fun Context.activity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.activity()
    else -> null
}

/** This phone's choices. */
@Composable
actual fun rememberAppChoices(): AppChoices {
    val context = LocalContext.current
    return remember(context) { AndroidAppChoices(context) }
}
