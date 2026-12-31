/*
 * The stories beside the editor on a window of 1000 or wider (S1-E16-33; boards D01 and D05 for
 * tablets, 28 Dec 2026).
 * Who calls it: WriteRoot for the tab, and RouteScreen for AppRoute.ChapterEditor.
 * What it calls next: PageWithColumn, StoryColumn and ChapterEditorScreen.
 *
 * Moving between stories never leaves the page and never loses a word: the editor that closes saves
 * its text first, as it does when the writer goes back.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BesideList
import tech.ghemotoc.ui.components.ColumnShown
import tech.ghemotoc.ui.components.ColumnWords
import tech.ghemotoc.ui.components.OpenPage
import tech.ghemotoc.ui.components.PageWithColumn
import tech.ghemotoc.ui.components.hasRoomForColumn
import tech.ghemotoc.ui.components.rememberOpenPage
import tech.ghemotoc.ui.components.rememberSideColumnMemory
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.recipes.LocalStoriesMakeRoom
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__closeStories
import tech.ghemotoc.ui.resources.appWrite__openStories
import tech.ghemotoc.ui.theme.GhemotocSize

/** The note that says the writer closed the list; never change it, or everyone's list opens again. */
private const val CLOSED_NOTE = "write-stories-closed"

/**
 * The editor opened on top of another page: with the stories beside it where there is room.
 *
 * @param code the chapter it opens on; the writer may move to another one from the list.
 */
@Composable
fun ChapterEditorPage(code: String, modifier: Modifier = Modifier) {
    val page = rememberOpenPage(AppRoute.ChapterEditor(code))
    val route = page.route ?: return
    if (hasRoomForColumn()) {
        val backend = LocalGhemotocBackend.current
        val model = viewModel(key = "write") { WriteViewModel(backend) }
        RefreshOnReturn(model.loader)
        WritePanes(model, route, page, modifier, onEmpty = LocalAppNavigator.current::back)
    } else {
        BesidePage(route, modifier) {}
    }
}

/**
 * The list and the page beside it.
 *
 * @param route the page beside the list now.
 * @param page changes it.
 * @param onEmpty called when the open chapter is gone and there is nothing else to write in.
 */
@Composable
internal fun WritePanes(model: WriteViewModel, route: AppRoute, page: OpenPage, modifier: Modifier, onEmpty: () -> Unit) {
    FollowStories(model, route, page, onEmpty)
    // A panel beside a recipe takes the place of the stories for as long as it is open.
    var hasPanel by remember { mutableStateOf(false) }
    val makeRoom = remember { { isOpen: Boolean -> hasPanel = isOpen } }
    PageWithColumn(
        rememberSideColumnMemory(CLOSED_NOTE),
        GhemotocSize.storyColumn,
        ColumnWords(stringResource(Res.string.appWrite__openStories), stringResource(Res.string.appWrite__closeStories)),
        modifier,
        if (hasPanel) ColumnShown.Never else ColumnShown.AsChosen,
        column = { closeButton -> StoryColumn(model, route, page::show, closeButton) },
    ) {
        // A chapter opened from here, such as one just added, takes this one's place.
        BesideList(route, page, "beside-stories", isBeside = { it is AppRoute.ChapterEditor }) {
            CompositionLocalProvider(LocalStoriesMakeRoom provides makeRoom) {
                BesidePage(route, Modifier, model.loader::reloadAfterChange)
            }
        }
    }
}

/** A chapter, or the page that adds the first one to a story. @param onChanged a chapter was published or taken back. */
@Composable
private fun BesidePage(route: AppRoute, modifier: Modifier, onChanged: () -> Unit) {
    when (route) {
        is AppRoute.ChapterEditor -> ChapterEditorScreen(route.chapterCode, modifier, onChanged)
        is AppRoute.StoryChapters -> StoryChaptersScreen(route.storySlug, modifier)
        else -> Unit
    }
}

/**
 * Keeps the open page and the list in step: a chapter made a moment ago gets into the list, and one
 * that was deleted gives its place to another, unless this device still has words of it.
 */
@Composable
private fun FollowStories(model: WriteViewModel, route: AppRoute, page: OpenPage, onEmpty: () -> Unit) {
    val desk = LocalGhemotocBackend.current.writingDesk
    val state by model.loader.state.collectAsStateWithLifecycle()
    val content = (state as? ScreenState.Ready)?.value
    // Saved, because a chapter can be deleted on a page that opened on top of this one.
    var listed by rememberSaveable { mutableStateOf<String?>(null) }
    LaunchedEffect(content, route) {
        if (content == null) return@LaunchedEffect
        val isListed = content.storyOf(route) != null
        val hasWordsHere = desk.keptDrafts().any { AppRoute.ChapterEditor(it.place.code) == route }
        when {
            isListed -> listed = route.key
            listed != route.key -> model.loader.refreshQuietly()
            !hasWordsHere -> {
                val next = firstPageOf(content)
                if (next == null) onEmpty() else page.show(next)
            }
        }
    }
}
