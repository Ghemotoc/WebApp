/*
 * One prompt of the library with the stories written from it (S1-E16-83; boards D35 and D35b; the website's
 * /prompts/the-quiet-dragon-2).
 * Who calls it: RouteScreen for the route LibraryPrompt, from "Read 2 stories" and from a story's own page.
 * What it calls next: OnePromptViewModel, ShelfCovers and the window for a new story.
 *
 * Reports: the team wrote the prompt, and every story has Report on its own page.
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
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
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.browse.ShelvesSkeleton
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickLinkRow
import tech.ghemotoc.ui.components.PickLinks
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.prompts__one__empty
import tech.ghemotoc.ui.resources.prompts__one__moreLike
import tech.ghemotoc.ui.resources.prompts__one__written
import tech.ghemotoc.ui.resources.prompts__surprise
import tech.ghemotoc.ui.resources.prompts__topic__back
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.stories.ShelfCovers
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the prompt on screen; "Surprise me" puts another in its place. */
internal class OnePromptViewModel(backend: GhemotocBackend, language: String, first: Int) : ViewModel() {
    private val library = PromptLibraryRepository(backend.calls, language)
    private val failed = MutableStateFlow(false)
    private var number = first

    /** The prompt and its stories. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) {
        when (val answer = library.one(number)) {
            is DataResult.Failure -> answer
            is DataResult.Success -> answer.value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
        }
    }

    /** True when the last "Surprise me" brought nothing. */
    val hasFailed: StateFlow<Boolean> = failed.asStateFlow()

    /** Opens another prompt by chance, of any kind. */
    fun surprise() {
        viewModelScope.launch {
            val next = (library.random(PromptWish(), butNot = number) as? DataResult.Success)?.value
            failed.value = next == null
            if (next != null) {
                number = next.number
                loader.tryAgain()
            }
        }
    }
}

/** The page. @param number the prompt's number. */
@Composable
fun OnePromptScreen(number: Int, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "prompt-$number-$language") { OnePromptViewModel(backend, language, number) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.prompts__topic__back)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, model.loader::tryAgain, { ShelvesSkeleton() }) { page -> OnePrompt(page, model) }
    }
}

/** The prompt, its stories and the way to more. */
@Composable
private fun OnePrompt(page: OneLibraryPrompt, model: OnePromptViewModel) {
    val navigator = LocalAppNavigator.current
    val hasFailed by model.hasFailed.collectAsStateWithLifecycle()
    val prompt = page.prompt
    PageList {
        item(key = "prompt") {
            PageSection {
                Column {
                    PromptWords(prompt, GhemotocText.passage)
                    if (page.isListed) {
                        // As on the card: across a phone, and from where the words start on a tablet.
                        ButtonGroup(
                            Modifier.padding(top = GhemotocSpace.large, bottom = GhemotocSpace.small),
                            fillsColumn = true,
                            isBesideCover = hasSideMenu(windowSize()),
                        ) {
                            MainButton(startWords(prompt.kind), startFrom(prompt))
                        }
                    }
                    PickLinkRow(PickLinks(stringResource(Res.string.prompts__surprise), model::surprise, hasFailed = hasFailed))
                }
            }
        }
        item(key = "written") {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                PageSection(top = GhemotocSpace.large) { WrittenTitle(hasStories = page.stories.isNotEmpty(), page.isListed) }
                if (page.stories.isNotEmpty()) ShelfCovers(page.stories, onOpen = { navigator.open(AppRoute.Story(it.slug)) })
            }
        }
        item(key = "more") {
            PageSection(top = GhemotocSpace.section) {
                SettingsGroup(stringResource(Res.string.prompts__one__moreLike)) {
                    row { SettingRow(topicLabel(prompt.kind, prompt.topic), { navigator.open(AppRoute.PromptList(prompt.kind, prompt.topic)) }) }
                    row { SettingRow(kindTitle(prompt.kind), { navigator.open(AppRoute.PromptList(prompt.kind)) }) }
                }
            }
        }
    }
}

/** What stands over the covers; without stories an invitation, unless nobody can start from the prompt any more. */
@Composable
private fun WrittenTitle(hasStories: Boolean, isListed: Boolean) = Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
    SectionTitle(stringResource(Res.string.prompts__one__written))
    if (!hasStories && isListed) {
        Text(stringResource(Res.string.prompts__one__empty), style = GhemotocText.body, color = GhemotocTokens.colors.body)
    }
}
