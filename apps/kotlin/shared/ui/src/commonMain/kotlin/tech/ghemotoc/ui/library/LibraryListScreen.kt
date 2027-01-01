/*
 * Reading, Saved for later or Finished, as rows (APPS-LIB-1; opened from board X17).
 * Who calls it: RouteScreen, for the route LibraryList.
 * What it calls next: LibraryListViewModel and the story page.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__shelves__newChapter
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.chapterWords
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The page.
 *
 * @param listName which list, as its route names it.
 * @param modifier size and padding from the frame.
 */
@Composable
fun LibraryListScreen(listName: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val list = OwnList.fromKey(listName)
    val model = viewModel(key = "library-list-${list.key}") { LibraryListViewModel(backend, list) }.model
    val state by model.loader.state.collectAsStateWithLifecycle()
    RefreshOnReturn(model.loader)
    val title = stringResource(list.title)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, model.loader::tryAgain, { RowsSkeleton() }, { LibrarySignedOut() }) { content ->
            ListRows(stringResource(list.emptyLine), content, model::loadMore)
        }
    }
}

/** A row for each story, or how the list fills. */
@Composable
private fun ListRows(emptyLine: String, content: OwnListContent, onMore: () -> Unit) {
    val navigator = LocalAppNavigator.current
    if (content.pile.stories.isEmpty()) return StartPage { StartMessage(emptyLine, tile = GhemotocIcons.Library) }
    PageList {
        pageRows(content.pile.stories, key = { it.id }) { story ->
            StoryRow(
                story,
                meta = placeLine(story, content.places[story.slug]),
                onOpen = { navigator.open(AppRoute.Story(story.slug)) },
                end = newChapterEnd(content.places[story.slug]),
            )
        }
        if (content.pile.hasMore) {
            item(key = "more") { PageSection { MoreFoot(content.pile.stories.size, content.pile.hasMoreFailed, onMore) } }
        }
    }
}

/** "inkwolf · Chapter 3"; only the writer when there is no place to name. */
@Composable
private fun placeLine(story: StoryCardAnswer, place: CardPlaceAnswer?): String = metaLine(
    story.writer.shownName,
    place?.let { chapterWords(story, it.kind, it.kindNumber) },
)

/** "new chapter" at the row's end, once one came out after the reader stopped. */
@Composable
private fun newChapterEnd(place: CardPlaceAnswer?): RowEnd? =
    if (place?.hasNewChapter == true) RowEnd(stringResource(Res.string.library__shelves__newChapter)) else null

/** Grey blocks in the shape of the title and four rows. */
@Composable
internal fun ColumnScope.RowsSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth(0.5f).height(GhemotocSize.placeholderPageTitle))
    repeat(4) {
        Spacer(Modifier.height(GhemotocSpace.wide))
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderTallRow))
    }
}
