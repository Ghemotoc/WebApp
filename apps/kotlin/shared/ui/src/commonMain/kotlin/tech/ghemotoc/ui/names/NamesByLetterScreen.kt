/*
 * The names of a language that start with one letter (S1-E16-83; board D37c; the website's /character-names/swedish/t).
 * Who calls it: RouteScreen for the route NamesByLetter, from the letters on Character names.
 * What it calls next: NamesByLetterViewModel and NameRow.
 */
package tech.ghemotoc.ui.names

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.CharacterNamesRepository
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.letterOfSlug
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__checkConnection
import tech.ghemotoc.ui.resources.appWrite__characterNames
import tech.ghemotoc.ui.resources.names__letters__more
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Keeps the names; "More names" adds the next 200. */
internal class NamesByLetterViewModel(backend: GhemotocBackend, language: String, private val at: AppRoute.NamesByLetter) : ViewModel() {
    private val repository = CharacterNamesRepository(backend.calls, language)
    private val isAdding = MutableStateFlow(false)
    private val failed = MutableStateFlow(false)

    /** The names so far; page is the last part that came. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { part(1).orNotFound() }

    /** True while the next part is on its way. */
    val isBusy: StateFlow<Boolean> = isAdding.asStateFlow()

    /** True when it didn't come. */
    val hasFailed: StateFlow<Boolean> = failed.asStateFlow()

    private suspend fun part(page: Int) = repository.list(at.kind, at.languageSlug, at.letter, page)

    /** Adds the next part under the others. */
    fun more() {
        val shown = loader.page ?: return
        if (isAdding.value) return
        isAdding.value = true
        viewModelScope.launch {
            val next = (part(shown.page + 1) as? DataResult.Success)?.value
            failed.value = next == null
            if (next != null) loader.change { it.copy(names = it.names + next.names, page = next.page) }
            isAdding.value = false
        }
    }
}

/** The page. */
@Composable
fun NamesByLetterScreen(at: AppRoute.NamesByLetter, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "${at.key}-$language") { NamesByLetterViewModel(backend, language, at) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val usual = stringResource(Res.string.appWrite__characterNames)
    val title = (state as? ScreenState.Ready)?.value?.language?.many(at.kind) ?: usual
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, model.loader::tryAgain, { RowsSkeleton() }) { list ->
            val useName = rememberUseName()
            PageList {
                item(key = "title") { PageSection(top = GhemotocSpace.small) { SectionTitle(lettersLabel(letterOfSlug(at.letter), at.kind)) } }
                pageRows(list.names.withIndex().toList(), key = { it.index }) { (_, name) -> NameRow(name, showsLanguages = false, useName) }
                if (list.page < list.pages.size) item(key = "more") { PageSection(top = GhemotocSpace.medium) { MoreNames(model) } }
            }
        }
    }
}

/** The button for the next part. */
@Composable
private fun MoreNames(model: NamesByLetterViewModel) {
    val isBusy by model.isBusy.collectAsStateWithLifecycle()
    val hasFailed by model.hasFailed.collectAsStateWithLifecycle()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        ButtonGroup { QuietButton(stringResource(Res.string.names__letters__more), model::more, isResting = isBusy) }
        if (hasFailed) ProblemLine(stringResource(Res.string.appDownload__checkConnection))
    }
}
