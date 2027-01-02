/*
 * Every writing prompt that has started, each with the stories written from it (S1-E16-31; the
 * website's /prompts/earlier, S1-E11-107).
 * Who calls it: RouteScreen for the route EarlierPrompts: from Writing prompts, and from a prompt's tag in a
 * story's Details, which opens the page on that prompt. PromptsScreen shows it while the library has no
 * prompt in the app's language (S1-E16-83).
 * What it calls next: EarlierPromptsViewModel; PromptSection for each prompt.
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.browse.ShelvesSkeleton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__prompt__empty
import tech.ghemotoc.ui.resources.hub__promptsPage__intro
import tech.ghemotoc.ui.resources.prompts__week__earlier
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The line under the page's name stands before the first prompt. */
private const val ITEMS_BEFORE_PROMPTS = 1

/** Keeps the prompts while a story is open over them. */
class EarlierPromptsViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val prompts = PromptsRepository(backend.calls)

    /** The prompts. A visitor reads the same ones; which stories stand under them can differ. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { prompts.started(language) }
}

/** The page. @param promptId the prompt to open on, or null for the page's start. */
@Composable
fun EarlierPromptsScreen(promptId: String?, modifier: Modifier = Modifier) =
    EarlierPromptsScreen(promptId, stringResource(Res.string.prompts__week__earlier), modifier)

/** The same page under another [title], where it stands for the whole library. */
@Composable
internal fun EarlierPromptsScreen(promptId: String?, title: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val loader = viewModel(key = "prompts-$language") { EarlierPromptsViewModel(backend, language) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, loader::tryAgain, { ShelvesSkeleton() }) { PromptList(it, promptId) }
    }
}

/** The prompts under each other, or one line before the first one has started. */
@Composable
private fun PromptList(prompts: List<PromptAnswer>, promptId: String?) {
    val list = rememberLazyListState(initialFirstVisibleItemIndex = firstItem(prompts, promptId))
    val ofTheWeek = promptOfTheWeek(prompts)
    PageList(list) {
        item(key = "intro") { PageSection(top = GhemotocSpace.small) { Line(stringResource(Res.string.hub__promptsPage__intro)) } }
        if (prompts.isEmpty()) {
            item(key = "empty") { PageSection { Line(stringResource(Res.string.hub__hub__prompt__empty)) } }
        }
        items(prompts, key = { it.promptId }) { prompt -> PromptSection(prompt, isOfTheWeek = prompt == ofTheWeek) }
    }
}

/** A line of the page's own text. */
@Composable
private fun Line(words: String) = Text(words, style = GhemotocText.body, color = GhemotocTokens.colors.body)

/** Where the page opens: at the prompt [promptId] names, or at its start when it names none that is here. */
fun firstItem(prompts: List<PromptAnswer>, promptId: String?): Int {
    val place = prompts.indexOfFirst { it.promptId == promptId }
    return if (place < 0) 0 else place + ITEMS_BEFORE_PROMPTS
}
