/*
 * A writer's public bookshelves, each a band of colour with its books (APPS-HUB-6; board C06; the
 * website's ProfileBookshelvesPage).
 * Who calls it: RouteScreen, for AppRoute.WriterShelves.
 * What it calls next: WriterRepository.shelves(); a story's page through LocalAppNavigator.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextDecoration
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__bookshelves__none
import tech.ghemotoc.ui.resources.people__bookshelves__publicHeading
import tech.ghemotoc.ui.resources.people__bookshelves__stories
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the bookshelves while a story is open on top. */
class WriterShelvesViewModel(backend: GhemotocBackend, language: String, handle: String) : ViewModel() {
    private val repository = WriterRepository(backend.calls, language)

    /** Loads the page. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { repository.shelves(handle) }
}

/** The bookshelves, connected to the database. @param handle the writer's username. */
@Composable
fun WriterShelvesScreen(handle: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val loader = viewModel(key = "writer-shelves-$handle") { WriterShelvesViewModel(backend, language, handle) }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    WriterShelvesPage(handle, state, onTryAgain = loader::tryAgain, modifier)
}

/** The page for a given [state], with no database: what previews and tests draw. */
@Composable
fun WriterShelvesPage(
    handle: String,
    state: ScreenState<List<PublicShelfAnswer>>,
    onTryAgain: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val title = stringResource(Res.string.people__bookshelves__publicHeading)
    val shelves = (state as? ScreenState.Ready)?.value.orEmpty()
    val writerName = shelves.firstOrNull()?.owner?.shownName ?: "@$handle"
    val failedTries = rememberFailedTries(state)
    val navigator = LocalAppNavigator.current
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        ScreenTopBar(title, subtitle = writerName)
        if ((state as? ScreenState.Problem)?.problem == DataProblem.NotFound) {
            WriterUnavailable()
            return@Column
        }
        LazyColumn(Modifier.fillMaxSize()) {
            when (state) {
                ScreenState.Loading, ScreenState.Empty -> item(key = "loading") { PageSection { BandsSkeleton(title) } }
                is ScreenState.Problem -> item(key = "problem") {
                    PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain) }
                }
                is ScreenState.Ready -> shelfBands(
                    state.value,
                    writerName,
                    onOpenShelf = { navigator.open(AppRoute.Shelf(it)) },
                    onOpen = { navigator.open(AppRoute.Story(it)) },
                )
            }
            item(key = "foot") { PageFoot() }
        }
    }
}

/** One band a bookshelf, or a line when there is none (any more). */
private fun LazyListScope.shelfBands(
    shelves: List<PublicShelfAnswer>,
    writerName: String,
    onOpenShelf: (String) -> Unit,
    onOpen: (String) -> Unit,
) {
    if (shelves.isEmpty()) {
        item(key = "none") {
            PageSection {
                Text(
                    stringResource(Res.string.people__bookshelves__none, writerName),
                    style = GhemotocText.body,
                    color = GhemotocTokens.colors.body,
                )
            }
        }
    }
    itemsIndexed(shelves, key = { _, shelf -> shelf.id }) { index, shelf ->
        PageSection(top = GhemotocSpace.section) { ShelfBand(shelf, bandColour(index), onOpenShelf, onOpen) }
    }
}

/** Lilac, sky and yellow in turn, as in the Library. */
@Composable
private fun bandColour(index: Int): Color {
    val colors = GhemotocTokens.colors
    val turn = listOf(colors.cardLilac, colors.cardSky, colors.cardYellow)
    return turn[index % turn.size]
}

/** The name, which opens the bookshelf with every story, Share and Report; how many stories, and the covers. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ShelfBand(
    shelf: PublicShelfAnswer,
    colour: Color,
    onOpenShelf: (String) -> Unit,
    onOpen: (String) -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        FlowRow(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            Text(
                shelf.name,
                Modifier
                    .alignByBaseline()
                    .clickable(role = Role.Button) { onOpenShelf(shelf.id) }
                    .heightIn(min = GhemotocSize.touch)
                    .wrapContentHeight()
                    .semantics { heading() },
                style = GhemotocText.titleSection.copy(textDecoration = TextDecoration.Underline),
                color = GhemotocTokens.colors.link,
            )
            Text(
                pluralStringResource(Res.plurals.people__bookshelves__stories, shelf.storyCount, shelf.storyCount),
                Modifier.alignByBaseline(),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
            )
        }
        // An empty bookshelf has no band: a coloured strip with nothing in it says nothing.
        if (shelf.covers.isNotEmpty()) ShelfCovers(shelf, colour, onOpen)
    }
}

/** The covers in one line that scrolls sideways; each names its story for screen readers. */
@Composable
private fun ShelfCovers(shelf: PublicShelfAnswer, colour: Color, onOpen: (String) -> Unit) {
    // Chosen together, so two neighbours never share a pattern.
    val covers = remember(shelf) { coversForRow(shelf.covers.map { it.coverSource }) }
    LazyRow(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(GhemotocRadii.card)).background(colour),
        contentPadding = PaddingValues(GhemotocSpace.medium),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        itemsIndexed(shelf.covers) { index, story ->
            val writer = story.writer.shownName
            StoryCover(
                story.title,
                writer,
                covers[index],
                GhemotocSize.coverShelf,
                Modifier.clickable(role = Role.Button) { onOpen(story.slug) },
                spokenName = metaLine(story.title, writer),
            )
        }
    }
}

/** Two grey bands with a name above each (board X39). */
@Composable
private fun BandsSkeleton(pageName: String) {
    LoadingPlaceholder(pageName) {
        repeat(2) {
            SkeletonBlock(
                Modifier.fillMaxWidth(fraction = 0.5f).padding(top = GhemotocSpace.small).height(GhemotocSize.placeholderSectionTitle),
            )
            SkeletonBlock(
                Modifier
                    .fillMaxWidth()
                    .padding(top = GhemotocSpace.small, bottom = GhemotocSpace.section)
                    .height(GhemotocSize.placeholderShelf),
                RoundedCornerShape(GhemotocRadii.card),
            )
        }
    }
}
