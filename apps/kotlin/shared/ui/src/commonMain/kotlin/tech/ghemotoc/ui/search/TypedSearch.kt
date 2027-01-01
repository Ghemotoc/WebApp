/*
 * The field of a search that has one kind of result: the forums' and the spaces' (S1-E16-24).
 * Who calls it: ForumSearchViewModel and SpaceSearchViewModel.
 * What it calls next: the list it is given, with the words to look for.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__nothingFor
import tech.ghemotoc.ui.resources.appSearch__checkSpelling
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Shorter words find everything and nothing. */
private const val SHORTEST_SEARCH = 2

/** What is typed, and when it is searched. @param show lists the results of the words; null lists nothing. */
class TypedSearch(private val show: (String?) -> Unit) {
    /** What is in the field. */
    var typed by mutableStateOf("")
        private set

    /** The words the results are for, or null before a search. */
    var searched by mutableStateOf<String?>(null)
        private set

    /** True after a search for a single letter, until the field changes. */
    var isTooShort by mutableStateOf(false)
        private set

    /** The reader changed the field. An empty one takes the results away. */
    fun type(text: String) {
        typed = text
        isTooShort = false
        if (text.isEmpty()) look(null)
    }

    /** Searches for what is typed. @return true when a search started. */
    fun submit(): Boolean {
        val words = typed.trim()
        isTooShort = words.length < SHORTEST_SEARCH
        if (!isTooShort) look(words)
        return !isTooShort
    }

    private fun look(words: String?) {
        searched = words
        show(words)
    }
}

/** The search field as a page's bar; the keyboard goes once a search starts. */
@Composable
internal fun TypedSearchBar(search: TypedSearch, words: SearchFieldWords) {
    val focus = LocalFocusManager.current
    val actions = SearchFieldActions(
        type = search::type,
        search = { if (search.submit()) focus.clearFocus() },
        clear = { search.type("") },
    )
    SearchBar(words, search.typed, search.isTooShort, actions, focusOnOpening(isFirstPage = search.typed.isEmpty()))
}

/** "Nothing for “tence”", with what to try. @param modifier room above it, where it stands in a list. */
@Composable
internal fun NothingFound(term: String, modifier: Modifier = Modifier.padding(top = GhemotocSpace.section)) = StartMessage(
    stringResource(Res.string.appForums__nothingFor, term),
    stringResource(Res.string.appSearch__checkSpelling),
    modifier,
    tile = GhemotocIcons.Search,
)
