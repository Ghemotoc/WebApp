/*
 * Draws the screen for a pushed route (APPS-ANDROID-2; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: the Android frame (one NavHost destination per route key) and the iPhone bridge
 * (one hosted view controller per pushed route).
 * What it calls next: each area's screen, as the area builders add them. Until then a route
 * draws an empty page; opening and going back already work on both phones.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.browse.BrowseScreen
import tech.ghemotoc.ui.browse.ClassicsScreen
import tech.ghemotoc.ui.browse.StoryListScreen
import tech.ghemotoc.ui.reader.ReaderScreen
import tech.ghemotoc.ui.search.SearchScreen
import tech.ghemotoc.ui.story.AboutStoryScreen
import tech.ghemotoc.ui.story.ContentsScreen
import tech.ghemotoc.ui.story.StoryScreen
import tech.ghemotoc.ui.writer.WriterScreen
import tech.ghemotoc.ui.writer.WriterShelvesScreen

/**
 * Draws one pushed screen.
 *
 * @param route which screen.
 * @param modifier size and padding from the frame.
 */
@Composable
fun RouteScreen(route: AppRoute, modifier: Modifier = Modifier) {
    // Each branch is the entry point an area builder replaces with its screen.
    when (route) {
        is AppRoute.Story -> StoryScreen(route.storySlug, modifier)
        is AppRoute.StoryAbout -> AboutStoryScreen(route.storySlug, modifier)
        is AppRoute.StoryContents -> ContentsScreen(route.storySlug, modifier)
        is AppRoute.Chapter -> ReaderScreen(route.storySlug, route.chapterCode, modifier)
        is AppRoute.Writer -> WriterScreen(route.handle, modifier)
        is AppRoute.WriterShelves -> WriterShelvesScreen(route.handle, modifier)
        is AppRoute.StoryList -> StoryListScreen(route.kind, route.listKey, route.language, modifier)
        AppRoute.Browse -> BrowseScreen(modifier)
        AppRoute.Classics -> ClassicsScreen(modifier)
        AppRoute.Search -> SearchScreen(modifier)
        AppRoute.Settings -> EmptyRouteScreen(modifier)
    }
}

/** A blank screen that takes the space it is given, until an area builder adds the real one. */
@Composable
private fun EmptyRouteScreen(modifier: Modifier) {
    Box(modifier = modifier.fillMaxSize())
}
