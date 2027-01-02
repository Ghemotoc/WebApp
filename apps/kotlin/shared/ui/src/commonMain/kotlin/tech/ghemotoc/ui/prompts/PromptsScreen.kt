/*
 * Writing prompts (S1-E16-83; board D33; the website's /prompts): a prompt by chance, the prompt of this week with its
 * stories, and a few prompts of each kind.
 * Who calls it: RouteScreen for the route Prompts, from the Write tab.
 * What it calls next: PromptsViewModel, PickCard and PromptRow. While the library has no prompt in the app's language,
 * the page of the earlier prompts stands here, as on the website.
 *
 * Questions, closing words and "More to try" stay on the website (Sasha, 2 Jan 2027).
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.browse.ShelvesSkeleton
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HeadingWithLink
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickCard
import tech.ghemotoc.ui.components.PickLinks
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SaidAfterPress
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.prompts__band__more
import tech.ghemotoc.ui.resources.prompts__band__play
import tech.ghemotoc.ui.resources.prompts__band__poem
import tech.ghemotoc.ui.resources.prompts__band__story
import tech.ghemotoc.ui.resources.prompts__card__announced
import tech.ghemotoc.ui.resources.prompts__card__label
import tech.ghemotoc.ui.resources.prompts__find__help
import tech.ghemotoc.ui.resources.prompts__helper__again
import tech.ghemotoc.ui.resources.prompts__main__intro
import tech.ghemotoc.ui.resources.prompts__surprise
import tech.ghemotoc.ui.resources.prompts__topic__back
import tech.ghemotoc.ui.resources.prompts__week__earlier
import tech.ghemotoc.ui.resources.prompts__week__empty
import tech.ghemotoc.ui.resources.prompts__week__stories
import tech.ghemotoc.ui.resources.prompts__week__title
import tech.ghemotoc.ui.resources.prompts__week__write
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.stories.ShelfCovers
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How many prompts of each kind the page shows. */
private const val PROMPTS_OF_A_KIND = 3

/**
 * The prompt on the card after a press.
 *
 * @property prompt null while the one the page came with still stands there.
 * @property wish what the questions asked for. @property wasHelped true after the questions. @property hasFailed the last try brought none.
 */
internal data class PickedPrompt(
    val prompt: LibraryPrompt? = null,
    val wish: PromptWish = PromptWish(),
    val wasHelped: Boolean = false,
    val hasFailed: Boolean = false,
)

/** Keeps the page while a story is open over it. */
internal class PromptsViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    private val library = PromptLibraryRepository(backend.calls, language)
    private val card = MutableStateFlow(PickedPrompt())

    /** The page, or null while the language has no prompts. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { library.page() }

    /** What a press brought. */
    val picked: StateFlow<PickedPrompt> = card.asStateFlow()

    /** Another prompt of the same wish. */
    fun surprise() = pick(card.value.wish, card.value.wasHelped)

    /** The answer to the questions. */
    fun help(wish: PromptWish) = pick(wish, wasHelped = true)

    private fun pick(wish: PromptWish, wasHelped: Boolean) {
        val now = card.value.prompt ?: loader.page?.card ?: return
        viewModelScope.launch {
            val next = (library.random(wish, butNot = now.number) as? DataResult.Success)?.value
            card.update {
                if (next == null) it.copy(hasFailed = true) else PickedPrompt(next, wish, wasHelped)
            }
        }
    }
}

/** The page. */
@Composable
fun PromptsScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "prompt-library-$language") { PromptsViewModel(backend, language) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.prompts__topic__back)
    if ((state as? ScreenState.Ready)?.value == null && state is ScreenState.Ready) return EarlierPromptsScreen(null, title, modifier)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, model.loader::tryAgain, { ShelvesSkeleton() }) { page -> if (page != null) Library(page, model) }
    }
}

/** The parts under each other. */
@Composable
private fun Library(page: LibraryPage, model: PromptsViewModel) = PageList {
    item(key = "intro") {
        PageSection(top = GhemotocSpace.small) {
            Text(stringResource(Res.string.prompts__main__intro), style = GhemotocText.body, color = GhemotocTokens.colors.body)
        }
    }
    item(key = "card") { PageSection(top = GhemotocSpace.medium) { PromptCard(page, model) } }
    item(key = "week") { ThisWeek(page.week) }
    WritingKind.entries.forEach { kind -> shortList(kind, page.kinds[kind.key].orEmpty().take(PROMPTS_OF_A_KIND)) }
}

/** The prompt by chance, and the questions that bring one. */
@Composable
private fun PromptCard(page: LibraryPage, model: PromptsViewModel) {
    val picked by model.picked.collectAsStateWithLifecycle()
    var asks by rememberSaveable { mutableStateOf(false) }
    val prompt = picked.prompt ?: page.card
    val links = PickLinks(
        stringResource(Res.string.prompts__surprise),
        model::surprise,
        stringResource(if (picked.wasHelped) Res.string.prompts__helper__again else Res.string.prompts__find__help),
        { asks = true },
        picked.hasFailed,
    )
    val start = startFrom(prompt)
    PickCard(stringResource(Res.string.prompts__card__label), links, button = { MainButton(startWords(prompt.kind), start) }) {
        PromptWords(prompt, GhemotocText.body)
    }
    SaidAfterPress(picked.prompt?.let { stringResource(Res.string.prompts__card__announced, it.name) })
    if (asks) {
        PromptHelp(page.topics, onClose = { asks = false }) { wish ->
            asks = false
            model.help(wish)
        }
    }
}

/** A prompt's name over its words, on the card and on its own page. */
@Composable
internal fun PromptWords(prompt: LibraryPrompt, words: TextStyle) {
    val colors = GhemotocTokens.colors
    Text(
        prompt.name,
        Modifier.semantics { heading() },
        style = GhemotocText.titleStory.inLanguage(prompt.wordsLanguage),
        color = colors.heading,
    )
    Text(prompt.words, Modifier.padding(top = GhemotocSpace.small), style = words.inLanguage(prompt.wordsLanguage), color = colors.body)
}

/** The prompt of this week and its stories; between two weeks only the way to the earlier ones. */
@Composable
private fun ThisWeek(week: PromptAnswer?) {
    val navigator = LocalAppNavigator.current
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageSection(top = if (week == null) GhemotocSpace.small else GhemotocSpace.section) {
            Column {
                if (week != null) WeekWords(week)
                LinkButton(stringResource(Res.string.prompts__week__earlier), { navigator.open(AppRoute.EarlierPrompts()) })
                if (week != null) WeekStoriesTitle(hasStories = week.stories.isNotEmpty())
            }
        }
        if (week != null && week.stories.isNotEmpty()) ShelfCovers(week.stories, onOpen = { navigator.open(AppRoute.Story(it.slug)) })
    }
}

/** The prompt itself with its quiet button. */
@Composable
private fun WeekWords(week: PromptAnswer) {
    val colors = GhemotocTokens.colors
    SectionTitle(stringResource(Res.string.prompts__week__title))
    week.tagName?.let { name ->
        Text(name, Modifier.padding(top = GhemotocSpace.tiny), style = GhemotocText.titleCard.inLanguage(week.wordsLanguage), color = colors.heading)
    }
    Text(
        week.words,
        Modifier.padding(top = GhemotocSpace.tiny, bottom = GhemotocSpace.medium),
        style = GhemotocText.body.inLanguage(week.wordsLanguage),
        color = colors.body,
    )
    // The button starts where the words do.
    ButtonGroup(isBesideCover = true) { QuietButton(stringResource(Res.string.prompts__week__write), startStory(week.promptId, category = null)) }
}

/** What stands over the covers, or says that there are none yet. */
@Composable
private fun WeekStoriesTitle(hasStories: Boolean) {
    SectionTitle(stringResource(Res.string.prompts__week__stories), Modifier.padding(top = GhemotocSpace.small, bottom = GhemotocSpace.tiny))
    if (!hasStories) Text(stringResource(Res.string.prompts__week__empty), style = GhemotocText.body, color = GhemotocTokens.colors.body)
}

/** A few prompts of [kind], with the way to the others. */
private fun LazyListScope.shortList(kind: WritingKind, prompts: List<LibraryPrompt>) {
    if (prompts.isEmpty()) return
    item(key = "${kind.key}-title") {
        val navigator = LocalAppNavigator.current
        val title = kindTitle(kind)
        val more = stringResource(Res.string.prompts__band__more)
        PageSection(top = GhemotocSpace.large) {
            HeadingWithLink(title, more, spoken = "$more: $title") { navigator.open(AppRoute.PromptList(kind)) }
        }
    }
    pageRows(prompts, key = { "${kind.key}-${it.number}" }) { PromptRow(it) }
}

/** "Short story prompts", "Poem ideas" or "Scene prompts for plays". */
@Composable
internal fun kindTitle(kind: WritingKind): String = stringResource(
    when (kind) {
        WritingKind.Story -> Res.string.prompts__band__story
        WritingKind.Poem -> Res.string.prompts__band__poem
        WritingKind.Play -> Res.string.prompts__band__play
    },
)
