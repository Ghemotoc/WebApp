/*
 * Reading, Saved for later or Finished, as rows (APPS-LIB-1; opened from board X17).
 * Who calls it: RouteScreen, for the route LibraryList.
 * What it calls next: LibraryListViewModel and the story page.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__shelves__newChapter
import tech.ghemotoc.ui.signin.PageHeading
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryRow
import tech.ghemotoc.ui.stories.metaLine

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
    PushedPage(modifier) {
        val title = stringResource(list.title)
        LibraryPage(state, title, model.loader::tryAgain, { RowsSkeleton() }) { content ->
            ListRows(title, stringResource(list.emptyLine), content, model::loadMore)
        }
    }
}

/** The title and a row for each story, or how the list fills. */
@Composable
private fun ListRows(title: String, emptyLine: String, content: OwnListContent, onMore: () -> Unit) {
    val navigator = LocalAppNavigator.current
    LazyColumn {
        item(key = "title") { Box(Modifier.padding(top = 24.dp, bottom = 8.dp)) { PageHeading(title) } }
        if (content.pile.stories.isEmpty()) item(key = "empty") { PageText(emptyLine) }
        items(content.pile.stories, key = { it.id }) { story ->
            StoryRow(
                story,
                meta = placeLine(story, content.places[story.slug]),
                onOpen = { navigator.open(AppRoute.Story(story.slug)) },
            )
        }
        if (content.pile.hasMore) item(key = "more") { MoreFoot(content.pile.stories.size, content.pile.hasMoreFailed, onMore) }
    }
}

/** "inkwolf · Chapter 3 · new chapter"; only the writer when there is no place to name. */
@Composable
private fun placeLine(story: StoryCardAnswer, place: CardPlaceAnswer?): String = metaLine(
    story.writer.shownName,
    place?.let { chapterWords(story, it.kind, it.kindNumber) },
    if (place?.hasNewChapter == true) stringResource(Res.string.library__shelves__newChapter) else null,
)

/** Grey blocks in the shape of the title and four rows. */
@Composable
internal fun ColumnScope.RowsSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth(0.5f).height(32.dp))
    repeat(4) {
        Spacer(Modifier.height(20.dp))
        SkeletonBlock(Modifier.fillMaxWidth().height(52.dp))
    }
}
