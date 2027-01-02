/*
 * The page template of a tab and of every list (S1-E16-18a; ListPage on the design boards): the bar
 * stays at the top, the content scrolls under it, and a message stands in the middle of the room.
 * Who calls it: Home, Library, Write and Profile; Search and the lists follow in S1-E16-18b.
 * What it calls next: StatusBarStrip and the bar it is given, then PageList for content that
 * scrolls or StartPage for a message.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Pulling the page down reads it again. @property isRunning true until the answer is there. */
class PullToRefresh(val isRunning: Boolean, val refresh: () -> Unit)

/**
 * The page.
 *
 * @param modifier size and padding from the frame.
 * @param bar the page's name and its buttons: PageTitle on a tab, ScreenTopBar on a page with Back.
 * @param pull reads the page again when it is pulled down, or null where there is nothing to read.
 * @param foot a BottomBar that stays under the content, or null.
 * @param content a PageList or a StartPage; it fills the room under the bar.
 */
@Composable
fun ListPage(
    modifier: Modifier,
    bar: @Composable () -> Unit,
    pull: PullToRefresh? = null,
    foot: (@Composable () -> Unit)? = null,
    content: @Composable () -> Unit,
) {
    WithPageColor {
        Column(modifier.fillMaxSize().background(pageColor())) {
            StatusBarStrip()
            bar()
            // The foot already keeps clear of the phone's own bars, so the content doesn't do it again.
            val room = Modifier.weight(1f)
            val belowTheBar = if (foot == null) room else room.consumeWindowInsets(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom))
            Pulled(pull, belowTheBar, content)
            foot?.invoke()
        }
    }
}

/** The content, which can be pulled down where the page can be read again. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun Pulled(pull: PullToRefresh?, modifier: Modifier, content: @Composable () -> Unit) {
    if (pull == null) {
        Box(modifier.fillMaxSize()) { content() }
    } else {
        PullToRefreshBox(pull.isRunning, pull.refresh, modifier.fillMaxSize()) { content() }
    }
}

/**
 * Content that scrolls, with room at its foot to move the last line clear of the bars.
 *
 * @param list where it is scrolled to, for a page that moves it itself.
 * @param startsWithLine true when a LineUnderBar stands first and nothing else is under the page's title.
 */
@Composable
fun PageList(
    list: LazyListState = rememberLazyListState(),
    startsWithLine: Boolean = false,
    content: LazyListScope.() -> Unit,
) {
    val room = if (startsWithLine) roomUnderAppleTitle() else GhemotocSpace.none
    LazyColumn(Modifier.beginsHigher(room).fillMaxSize(), state = list, contentPadding = PaddingValues(top = room)) {
        content()
        item(key = "foot") { PageFoot() }
    }
}

/**
 * Rows under each other on the page's margins, with a line between them and none under the last.
 *
 * @param key what tells the rows apart.
 */
fun <T> LazyListScope.pageRows(rows: List<T>, key: (T) -> Any, row: @Composable (T) -> Unit) {
    itemsIndexed(rows, key = { _, item -> key(item) }) { index, item ->
        CompositionLocalProvider(LocalHasLineUnder provides (index < rows.lastIndex)) {
            PageSection(top = GhemotocSpace.none) { row(item) }
        }
    }
}

/**
 * What stands under the bar in each state, the same on every page.
 *
 * @param pageName for a screen reader's "Loading Home".
 * @param loading grey blocks in the shape of the page.
 * @param signedOut a whole page with the ways in, for a page that needs an account; null shows the usual message.
 * @param ready the page itself.
 */
@Composable
fun <T> ListPageState(
    state: ScreenState<T>,
    pageName: String,
    onTryAgain: () -> Unit,
    loading: @Composable ColumnScope.() -> Unit,
    signedOut: (@Composable () -> Unit)? = null,
    ready: @Composable (T) -> Unit,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        ScreenState.Loading -> PageList {
            item(key = "loading") { PageSection { LoadingPlaceholder(pageName, blocks = loading) } }
        }
        is ScreenState.Problem ->
            if (state.problem == DataProblem.SignedOut && signedOut != null) {
                signedOut()
            } else {
                StartPage { CouldNotLoad(state.problem, failedTries, onTryAgain) }
            }
        // Each page says itself what an empty list means, so no loader sends Empty here.
        ScreenState.Empty -> Unit
        is ScreenState.Ready -> ready(state.value)
    }
}
