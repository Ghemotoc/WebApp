/*
 * The windows that find a language or countries by name (S1-E16-35; the rows Language, Set in and
 * Hidden in of boards D16, D02 and D07).
 * Who calls it: the steps of a new story, and Story settings.
 * What it calls next: the phone's own names of languages and countries. The search waits for Search
 * or its button, as every search in the apps (Robert, 25 Dec 2026).
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.ImeAction
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.AppLanguages
import tech.ghemotoc.data.MOST_HIDDEN_IN
import tech.ghemotoc.data.MOST_SET_IN
import tech.ghemotoc.data.inPlainLetters
import tech.ghemotoc.data.worldCountries
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.platform.alphabetOf
import tech.ghemotoc.ui.platform.countryName
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__done
import tech.ghemotoc.ui.resources.appOwnStory__hiddenIn
import tech.ghemotoc.ui.resources.appOwnStory__noCountryMatch
import tech.ghemotoc.ui.resources.writing__newStory__language
import tech.ghemotoc.ui.resources.writing__newStory__languageNoMatch
import tech.ghemotoc.ui.resources.writing__newStory__languageSearch
import tech.ghemotoc.ui.resources.writing__setIn__full
import tech.ghemotoc.ui.resources.writing__setIn__hint
import tech.ghemotoc.ui.resources.writing__setIn__label
import tech.ghemotoc.ui.resources.writing__setIn__search
import tech.ghemotoc.ui.resources.writing__whereItShows__intro
import tech.ghemotoc.ui.search.SearchRow
import tech.ghemotoc.ui.story.interfaceLanguage

/** The most names a search shows; a longer word finds fewer. */
private const val MOST_FOUND = 40

/** A language or a country with its name in the reader's language. */
data class Place(val code: String, val name: String)

/**
 * The places whose name holds [searched], without minding capitals and accents. The names that
 * begin with it come first.
 */
fun placesNamed(places: List<Place>, searched: String): List<Place> {
    val wanted = searched.trim().inPlainLetters()
    if (wanted.isEmpty()) return emptyList()
    return places.filter { wanted in it.name.inPlainLetters() }
        .sortedBy { !it.name.inPlainLetters().startsWith(wanted) }
        .take(MOST_FOUND)
}

/** The names in alphabetical order; empty for the moment it takes to look them up. */
@Composable
private fun rememberPlaces(codes: List<String>, nameOf: (String, String) -> String): List<Place> {
    val language = interfaceLanguage()
    var places by remember(codes, language) { mutableStateOf(emptyList<Place>()) }
    LaunchedEffect(codes, language) {
        // Thousands of languages: away from the screen's own thread.
        places = withContext(Dispatchers.Default) {
            val alphabet = alphabetOf(language)
            codes.map { Place(it, nameOf(it, language)) }.sortedWith { one, other -> alphabet.compare(one.name, other.name) }
        }
    }
    return places
}

/**
 * The search field and what stands under it.
 *
 * @param noMatch says that nothing has the searched name.
 * @param rows draws the places: the found ones, or [usual] before a search.
 */
@Composable
private fun PlaceSearch(
    places: List<Place>,
    usual: List<Place>,
    label: String,
    noMatch: @Composable (String) -> String,
    rows: @Composable (List<Place>) -> Unit,
) {
    var typed by rememberSaveable { mutableStateOf("") }
    var searched by rememberSaveable { mutableStateOf("") }
    val search = { searched = typed }
    SearchRow(typed, search) {
        FieldBox(
            typed,
            onValueChange = {
                typed = it
                if (it.isBlank()) searched = ""
            },
            spokenName = label,
            typing = FieldTyping(KeyboardOptions(imeAction = ImeAction.Search), onKeyboardDone = search),
            placeholder = label,
        )
    }
    val shown = remember(places, usual, searched) { if (searched.isBlank()) usual else placesNamed(places, searched) }
    if (searched.isNotBlank() && shown.isEmpty()) HintLine(noMatch(searched.trim())) else rows(shown)
}

/**
 * Picks the language of a story or of a translation; a tap closes the window.
 *
 * @param codes every language a story can be in.
 * @param title the window's name; a translation is one of the languages, not the story's own.
 */
@Composable
internal fun LanguageWindow(
    codes: List<String>,
    picked: String,
    onClose: () -> Unit,
    title: String = stringResource(Res.string.writing__newStory__language),
    onPick: (String) -> Unit,
) {
    val places = rememberPlaces(codes, ::languageName)
    // Before a search: the languages of the app, and the story's own.
    val usual = remember(places, picked) { places.filter { it.code == picked || it.code in AppLanguages.codes } }
    WindowPage(title, onClose) {
        PlaceSearch(
            places,
            usual,
            stringResource(Res.string.writing__newStory__languageSearch),
            noMatch = { stringResource(Res.string.writing__newStory__languageNoMatch, it) },
        ) { shown ->
            ChoiceRows(shown, shown.firstOrNull { it.code == picked }, nameOf = { it.name }) {
                onPick(it.code)
                onClose()
            }
        }
    }
}

/** Picks where the story takes place. @param foot the button, with what went wrong. */
@Composable
internal fun SetInWindow(picked: List<String>, onChange: (List<String>) -> Unit, foot: WindowFoot, onClose: () -> Unit) =
    CountriesWindow(
        stringResource(Res.string.writing__setIn__label),
        if (picked.size >= MOST_SET_IN) {
            stringResource(Res.string.writing__setIn__full, MOST_SET_IN)
        } else {
            stringResource(Res.string.writing__setIn__hint, picked.size, MOST_SET_IN)
        },
        PickedCountries(picked, MOST_SET_IN, onChange),
        foot,
        onClose,
    )

/** Picks where nobody finds the story. */
@Composable
internal fun HiddenInWindow(picked: List<String>, onChange: (List<String>) -> Unit, foot: WindowFoot, onClose: () -> Unit) =
    CountriesWindow(
        stringResource(Res.string.appOwnStory__hiddenIn),
        stringResource(Res.string.writing__whereItShows__intro),
        PickedCountries(picked, MOST_HIDDEN_IN, onChange),
        foot,
        onClose,
    )

/** The countries that are ticked. @property most how many there can be. */
private class PickedCountries(val codes: List<String>, private val most: Int, private val onChange: (List<String>) -> Unit) {
    /** Ticks or unticks one; a tick over the limit does nothing, and the line above says so. */
    fun toggle(code: String) = when {
        code in codes -> onChange(codes - code)
        codes.size < most -> onChange(codes + code)
        else -> Unit
    }
}

/** The ticked countries, and the ones a search finds. */
@Composable
private fun CountriesWindow(title: String, hint: String, picked: PickedCountries, foot: WindowFoot, onClose: () -> Unit) {
    val places = rememberPlaces(worldCountries, ::countryName)
    // The rows stay where they are while the writer ticks and unticks them.
    val first = remember { picked.codes }
    val usual = remember(places, picked.codes) { places.filter { it.code in first || it.code in picked.codes } }
    WindowPage(title, onClose, buttons = foot.buttons, problem = foot.problem) {
        HintLine(hint)
        PlaceSearch(
            places,
            usual,
            stringResource(Res.string.writing__setIn__search),
            noMatch = { stringResource(Res.string.appOwnStory__noCountryMatch, it) },
        ) { shown ->
            SettingsGroup {
                shown.forEach { row { CheckRow(it.name, null, it.code in picked.codes) { _ -> picked.toggle(it.code) } } }
            }
        }
    }
}

/** What stands at the foot of a window. @property problem why the last press didn't work, or null. */
internal class WindowFoot(val problem: String? = null, val buttons: @Composable () -> Unit)

/** One button that closes the window: what was ticked is kept already. */
@Composable
internal fun doneFoot(onClose: () -> Unit) = WindowFoot { MainButton(stringResource(Res.string.appLibrary__done), onClose) }

/** "Romania, Sweden", in the reader's language. */
@Composable
internal fun countryNames(codes: List<String>): String {
    val language = interfaceLanguage()
    return remember(codes, language) { codes.joinToString { countryName(it, language) } }
}
