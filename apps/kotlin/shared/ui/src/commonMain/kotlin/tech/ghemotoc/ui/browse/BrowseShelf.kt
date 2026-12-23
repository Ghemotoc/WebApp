/*
 * A heading and its shelf, with the way to the whole list (APPS-HUB-5; boards A04 and X10).
 * Who calls it: Browse and Classics.
 * What it calls next: StoryShelf.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryShelf
import tech.ghemotoc.ui.stories.StoryShelfContent
import tech.ghemotoc.ui.stories.ViewMore
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Opens the whole of a list, in the shelf's language. */
internal fun AppNavigator.openWholeList(request: StoryListRequest) =
    open(AppRoute.StoryList(request.kind, request.key, request.language))

/** The shelf under its [title]; the covers scroll to the screen's edge. */
@Composable
internal fun BrowseShelf(title: String, content: StoryShelfContent) {
    val navigator = LocalAppNavigator.current
    val viewMore = ViewMore(title, content.total) { navigator.openWholeList(content.request) }
    Column(
        Modifier
            .fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(top = GhemotocSpace.section),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        SectionHeading(title, Modifier.padding(horizontal = GhemotocSpace.pageMargin))
        StoryShelf(
            content.stories,
            edge = GhemotocSpace.pageMargin,
            onOpen = { navigator.open(AppRoute.Story(it.slug)) },
            viewMore = viewMore.takeIf { content.hasMore },
        )
    }
}

/** Grey blocks in the shape of two shelves. */
@Composable
internal fun ColumnScope.ShelvesSkeleton() {
    repeat(2) {
        SkeletonBlock(
            Modifier
                .padding(top = GhemotocSpace.small, bottom = GhemotocSpace.medium)
                .fillMaxWidth(0.4f)
                .height(GhemotocSize.placeholderRowTitle),
        )
        Row(
            Modifier.fillMaxWidth().padding(bottom = GhemotocSpace.section),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        ) {
            repeat(3) {
                SkeletonBlock(Modifier.weight(1f).aspectRatio(2f / 3f), RoundedCornerShape(GhemotocRadii.cover))
            }
        }
    }
}
