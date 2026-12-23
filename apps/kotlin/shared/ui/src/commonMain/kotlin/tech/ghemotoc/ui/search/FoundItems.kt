/*
 * The rows of a list that grows as the reader scrolls (S1-E16-18b; its own file since S1-E16-24).
 * Who calls it: the results of Search, and the lists of threads, posts and spaces.
 * What it calls next: whatever rows the page passes; MoreFoot asks for the next ones.
 */
package tech.ghemotoc.ui.search

import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.search__page__heading
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * A list that grows, in each of its states.
 *
 * @param key tells the states of two lists on one page apart.
 * @param pageName for a screen reader's "Loading Search", which is also the usual name.
 * @param empty what to say when nothing was found.
 * @param rows the rows of a list with something in it.
 */
internal fun <Item> LazyListScope.foundItems(
    state: ScreenState<Listed<Item>>,
    failedTries: Int,
    key: String,
    onTryAgain: () -> Unit,
    onMore: () -> Unit,
    pageName: String? = null,
    empty: @Composable () -> Unit,
    rows: LazyListScope.(Listed<Item>) -> Unit,
) {
    when (state) {
        ScreenState.Loading, ScreenState.Empty -> item(key = "$key-loading") {
            PageSection { LoadingPlaceholder(pageName ?: stringResource(Res.string.search__page__heading)) { RowsSkeleton() } }
        }
        is ScreenState.Problem -> item(key = "$key-problem") {
            PageSection { CouldNotLoad(state.problem, failedTries, onTryAgain) }
        }
        is ScreenState.Ready -> {
            if (state.value.items.isEmpty()) item(key = "$key-none") { PageSection { empty() } }
            rows(state.value)
            if (state.value.hasMore) item(key = "$key-more") {
                PageSection(top = GhemotocSpace.none) { MoreFoot(state.value.items.size, state.value.hasMoreFailed, onMore) }
            }
        }
    }
}
