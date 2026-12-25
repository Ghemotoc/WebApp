/*
 * Things only the phone itself can do for a shared screen (APPS-HUB-2): its share menu, the names of
 * languages and countries, their alphabetical order (S1-E16-30) and whether it can blur a page.
 * Who calls it: the story screens, and later the reader.
 * What it calls next: androidMain and iosMain, one answer per platform.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/**
 * Opens the phone's own share menu, so a link goes to whichever app the reader picks.
 *
 * @return a function that shares the text it is given.
 */
@Composable
expect fun rememberShareText(): (String) -> Unit

/**
 * The name of a language, from the phone's own list: stories can be in any language of the world.
 *
 * @param languageCode the language, such as "en" or "rom".
 * @param inLanguage the language to write the name in ("ro" gives "engleză").
 * @return the name, or [languageCode] when the phone doesn't know it.
 */
expect fun languageName(languageCode: String, inLanguage: String): String

/**
 * The name of a country, from the phone's own list.
 *
 * @param countryCode two capital letters, such as "SE".
 * @param inLanguage the language to write the name in ("sv" gives "Sverige").
 * @return the name, or [countryCode] when the phone doesn't know it.
 */
expect fun countryName(countryCode: String, inLanguage: String): String

/** The alphabetical order of [language]: "Österreich" is under O in German and "Österrike" last in Swedish. */
expect fun alphabetOf(language: String): Comparator<String>

/**
 * Whether the phone can blur what is drawn. Android can since version 12; on an older one a page
 * that must not be read is covered with a plain colour instead (board B25, notes).
 */
expect val canBlurPages: Boolean

/** True on an iPhone or iPad, for the few rules that only Apple's App Store has. */
expect val isApplePhone: Boolean
