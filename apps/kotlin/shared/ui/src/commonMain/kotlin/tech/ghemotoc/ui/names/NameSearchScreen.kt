/*
 * Names by what they mean (S1-E16-83; boards D38 and D38b).
 * Who calls it: RouteScreen for the route NameSearch, from "Search by meaning".
 * What it calls next: NameSearchViewModel and NameRow.
 *
 * The word is kept in memory only, never in the route, a saved state or a log, and it is sent only after Search
 * (LEGAL and PRIVACY, 31 Dec 2026).
 */
package tech.ghemotoc.ui.names

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.imePadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.CharacterNamesRepository
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.FoundNames
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.forums__search__tooShort
import tech.ghemotoc.ui.resources.names__search__found
import tech.ghemotoc.ui.resources.names__search__label
import tech.ghemotoc.ui.resources.names__search__more
import tech.ghemotoc.ui.resources.names__search__none
import tech.ghemotoc.ui.resources.names__search__placeholder
import tech.ghemotoc.ui.resources.names__search__similar
import tech.ghemotoc.ui.resources.names__search__simpler
import tech.ghemotoc.ui.search.SearchFieldWords
import tech.ghemotoc.ui.search.TypedSearch
import tech.ghemotoc.ui.search.TypedSearchBar
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the results while a name is used. */
internal class NameSearchViewModel(backend: GhemotocBackend, language: String, kind: NamesKind, languageSlug: String?) : ViewModel() {
    private val repository = CharacterNamesRepository(backend.calls, language)
    private val results = MutableStateFlow<ScreenState<FoundNames>?>(null)
    private var running: Job? = null

    /** What was found, or null before a search. */
    val found: StateFlow<ScreenState<FoundNames>?> = results.asStateFlow()

    /** The field. */
    val search = TypedSearch { word ->
        running?.cancel()
        results.value = if (word == null) null else ScreenState.Loading
        if (word != null) {
            running = viewModelScope.launch {
                results.value = when (val answer = repository.withMeaning(kind, languageSlug, word)) {
                    is DataResult.Failure -> ScreenState.Problem(answer.problem)
                    is DataResult.Success -> ScreenState.Ready(answer.value)
                }
            }
        }
    }
}

/** The page. */
@Composable
fun NameSearchScreen(kind: NamesKind, languageSlug: String?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "name-search-${kind.key}-$languageSlug-$language") { NameSearchViewModel(backend, language, kind, languageSlug) }
    val state by model.found.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.names__search__label)
    val words = SearchFieldWords(title, stringResource(Res.string.names__search__placeholder), stringResource(Res.string.forums__search__tooShort))
    ListPage(modifier.imePadding(), bar = { TypedSearchBar(model.search, words) }) {
        val shown = state ?: return@ListPage
        ListPageState(shown, title, { model.search.submit() }, { RowsSkeleton() }) { found ->
            FoundNamesList(found, model.search.searched.orEmpty(), rememberUseName())
        }
    }
}

/** The names, or what to try when there are none. @param word what was looked for. */
@Composable
private fun FoundNamesList(found: FoundNames, word: String, useName: (String) -> Unit) = PageList {
    val isMeaning = found.names.isNotEmpty() && !found.isSpelling
    item(key = "title") {
        PageSection(top = GhemotocSpace.small) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                SectionTitle(stringResource(if (isMeaning) Res.string.names__search__found else Res.string.names__search__none, word))
                if (!isMeaning) {
                    val line = if (found.names.isEmpty()) Res.string.names__search__simpler else Res.string.names__search__similar
                    Text(stringResource(line), style = GhemotocText.body, color = GhemotocTokens.colors.body)
                }
            }
        }
    }
    pageRows(found.names.withIndex().toList(), key = { it.index }) { (_, name) -> NameRow(name, showsLanguages = true, useName) }
    if (isMeaning) {
        item(key = "more") { PageSection(top = GhemotocSpace.medium) { HintLine(stringResource(Res.string.names__search__more)) } }
    }
}
