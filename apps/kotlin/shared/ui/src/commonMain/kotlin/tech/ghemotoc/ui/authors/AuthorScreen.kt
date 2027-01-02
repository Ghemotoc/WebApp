/*
 * The page of a classic writer inside the app (S1-E16-111; the website's /authors/<slug>).
 * Who calls it: RouteScreen, for AppRoute.Author: the writer's name on a classic's story page, and
 * links to the website's page.
 * What it calls next: AuthorLoader; AuthorParts for what stands above the list; the story page
 * through LocalAppNavigator.
 */
package tech.ghemotoc.ui.authors

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyGridScope
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.columnMargin
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.authorPages__kindGroups__anthem
import tech.ghemotoc.ui.resources.authorPages__kindGroups__essay
import tech.ghemotoc.ui.resources.authorPages__kindGroups__fairy_tale
import tech.ghemotoc.ui.resources.authorPages__kindGroups__novel
import tech.ghemotoc.ui.resources.authorPages__kindGroups__play
import tech.ghemotoc.ui.resources.authorPages__kindGroups__poem
import tech.ghemotoc.ui.resources.authorPages__kindGroups__short_story
import tech.ghemotoc.ui.resources.authorPages__works__filter
import tech.ghemotoc.ui.resources.authorPages__works__he
import tech.ghemotoc.ui.resources.authorPages__works__loadFailed
import tech.ghemotoc.ui.resources.authorPages__works__she
import tech.ghemotoc.ui.resources.authorPages__works__they
import tech.ghemotoc.ui.resources.authorPages__works__unknown
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.stories.CoverColumns
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.storyFactsOfOneWriter
import tech.ghemotoc.ui.stories.storyGrid
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What a tap on the page can do. */
internal class AuthorActions(
    val openStory: (storySlug: String) -> Unit,
    val showKind: (kind: String?) -> Unit,
    val tryAgain: () -> Unit,
    val moreWorks: () -> Unit,
    val tryWorksAgain: () -> Unit,
)

/** The page, connected to the database. @param slug the writer's address name. */
@Composable
fun AuthorScreen(slug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val loader = viewModel(key = "author-$slug") { AuthorViewModel(backend, slug) }.author
    val page by loader.page.state.collectAsStateWithLifecycle()
    val works by loader.works.state.collectAsStateWithLifecycle()
    val request by loader.works.request.collectAsStateWithLifecycle()
    val actions = AuthorActions(
        openStory = { navigator.open(AppRoute.Story(it)) },
        showKind = loader::showKind,
        tryAgain = loader.page::tryAgain,
        moreWorks = loader.works::loadMore,
        tryWorksAgain = loader.works::tryAgain,
    )
    AuthorPage(page, works, request?.kind, actions, modifier)
}

/** The page for a given state, with no database: what previews and tests draw. @param kind the kind listed. */
@Composable
internal fun AuthorPage(
    page: ScreenState<AuthorPageAnswer>,
    works: ScreenState<Listed<StoryCardAnswer>>,
    kind: String?,
    actions: AuthorActions,
    modifier: Modifier = Modifier,
) {
    val name = (page as? ScreenState.Ready)?.value?.name.orEmpty()
    // The bar has no title: the name stands once, in large letters, at the top of the page.
    ListPage(modifier, { ScreenTopBar() }) {
        ListPageState(page, name, actions.tryAgain, {}) { author -> AuthorGrid(author, works, kind, actions) }
    }
}

/** One scrolling page: the writer, then their other works as covers, or as rows with large text. */
@Composable
private fun AuthorGrid(
    author: AuthorPageAnswer,
    works: ScreenState<Listed<StoryCardAnswer>>,
    kind: String?,
    actions: AuthorActions,
) {
    val listed = (works as? ScreenState.Ready)?.value
    // The work under "Start here" isn't listed a second time.
    val stories = listed?.items.orEmpty().filterNot { it.id == author.best.id }
    val covers = remember(stories) { coversForRow(stories.map { it.coverSource }) }
    // The words on a cover can't grow, so with large text the covers become rows.
    val isLarge = hasLargeText()
    BoxWithConstraints(Modifier.fillMaxSize().windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))) {
        LazyVerticalGrid(
            columns = CoverColumns,
            modifier = Modifier.fillMaxSize(),
            contentPadding = columnMargin(maxWidth).let { side -> PaddingValues(start = side, end = side) },
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            wholeLine("head") { AuthorHead(author) }
            wholeLine("facts") { AuthorFacts(author, actions.openStory) }
            wholeLine("life") { AuthorLife(author) }
            wholeLine("start") { AuthorStartHere(author, actions.openStory) }
            // A writer whose only listed work is "Start here" has no other works to head.
            if (stories.isNotEmpty() || kind != null || works !is ScreenState.Ready) {
                wholeLine("works-head") { WorksHead(author, kind, actions.showKind) }
            }
            if (works is ScreenState.Problem) wholeLine("works-failed") { WorksFailed(actions.tryWorksAgain) }
            if (isLarge) workRows(stories, actions.openStory) else storyGrid(stories, covers) { actions.openStory(it.slug) }
            if (listed != null && listed.hasMore) {
                wholeLine("more") { MoreFoot(listed.items.size, listed.hasMoreFailed, actions.moreWorks) }
            }
            wholeLine("foot") { PageFoot() }
        }
    }
}

/** "His other works" and, with two kinds or more, a chip for each; a second tap shows every work. */
@Composable
private fun WorksHead(author: AuthorPageAnswer, picked: String?, onPick: (String?) -> Unit) {
    val heading = when (author.pronoun) {
        "he" -> Res.string.authorPages__works__he
        "she" -> Res.string.authorPages__works__she
        "they" -> Res.string.authorPages__works__they
        else -> Res.string.authorPages__works__unknown
    }
    val filter = stringResource(Res.string.authorPages__works__filter)
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.section, bottom = GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        SectionTitle(stringResource(heading))
        val kinds = author.kinds.mapNotNull { entry -> kindName(entry.kind)?.let { entry to it } }
        if (kinds.size < 2) return@Column
        ChipRow {
            kinds.forEach { (entry, name) ->
                val words = stringResource(name) + " · " + entry.count
                Chip(words, isOn = entry.kind == picked, spokenName = "$filter: $words") {
                    onPick(entry.kind.takeUnless { it == picked })
                }
            }
        }
    }
}

/** The plural name of a kind of work; null for a kind this version doesn't know. */
private fun kindName(kind: String) = when (kind) {
    "novel" -> Res.string.authorPages__kindGroups__novel
    "short_story" -> Res.string.authorPages__kindGroups__short_story
    "fairy_tale" -> Res.string.authorPages__kindGroups__fairy_tale
    "poem" -> Res.string.authorPages__kindGroups__poem
    "play" -> Res.string.authorPages__kindGroups__play
    "essay" -> Res.string.authorPages__kindGroups__essay
    "anthem" -> Res.string.authorPages__kindGroups__anthem
    else -> null
}

/** The list didn't come; the rest of the page stays. */
@Composable
private fun WorksFailed(onTryAgain: () -> Unit) {
    StartMessage(stringResource(Res.string.authorPages__works__loadFailed)) {
        QuietButton(stringResource(Res.string.appStates__tryAgain), onTryAgain)
    }
}

/** The works as rows with a title and its facts, with no line under the last. */
private fun LazyGridScope.workRows(stories: List<StoryCardAnswer>, onOpen: (String) -> Unit) =
    itemsIndexed(stories, key = { _, story -> story.id }, span = { _, _ -> GridItemSpan(maxLineSpan) }) { index, story ->
        CompositionLocalProvider(LocalHasLineUnder provides (index < stories.lastIndex)) {
            StoryRow(story, storyFactsOfOneWriter(story), onOpen = { onOpen(story.slug) })
        }
    }

/** An item as wide as the grid. */
private fun LazyGridScope.wholeLine(name: String, content: @Composable () -> Unit) =
    item(key = name, span = { GridItemSpan(maxLineSpan) }) { content() }
