/*
 * The name of a story's language in the language of the app (S1-E16-40).
 * Who calls it: the pages of a story's languages and Story settings.
 * What it calls next: the phone's own list of names.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.compose.runtime.Composable
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.story.interfaceLanguage

/** "Romanian" in English and "Rumänska" in Swedish. */
@Composable
internal fun languageNameHere(code: String): String = languageName(code, interfaceLanguage())
