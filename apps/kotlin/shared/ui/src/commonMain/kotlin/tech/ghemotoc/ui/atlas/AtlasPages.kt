/*
 * The pages of a writer's Story Atlas and the way to each (S1-E16-28; boards E21 to E38 of
 * 23 Dec 2026).
 * Who calls it: RouteScreen for AppRoute.Atlas.
 * What it calls next: the page the route names.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.storyworld.SharedPlace
import tech.ghemotoc.ui.storyworld.StoryWorldScreen

/** One page of the Atlas. @property pageName its name in the route's key. */
enum class AtlasPage(val pageName: String) {
    Home("home"),
    Characters("characters"),
    Character("character"),
    World("world"),
    Entry("entry"),
    Storyline("storyline"),
    Timeline("timeline"),
    Notes("notes"),
    Marketing("marketing"),
    Readers("readers"),
    Preview("preview"),
    ;

    companion object {
        /** The page called [pageName], or null for a name from another version of the app. */
        fun named(pageName: String): AtlasPage? = entries.firstOrNull { it.pageName == pageName }
    }
}

/**
 * The page.
 *
 * @param storySlug whose Atlas.
 * @param itemId the character, the entry or the section of the story world; null where the page
 *   shows the whole of its part. The preview opens a character or an entry with it too.
 * @param modifier size and padding from the frame.
 */
@Composable
internal fun AtlasScreen(storySlug: String, page: AtlasPage, itemId: String?, modifier: Modifier) {
    when (page) {
        AtlasPage.Home -> AtlasHomePage(storySlug, modifier)
        AtlasPage.Characters -> CharactersPage(storySlug, modifier)
        AtlasPage.Character -> CharacterPage(storySlug, itemId.orEmpty(), modifier)
        AtlasPage.World -> WorldPage(storySlug, itemId, modifier)
        AtlasPage.Entry -> EntryPage(storySlug, itemId.orEmpty(), modifier)
        AtlasPage.Storyline -> StorylinePage(storySlug, modifier)
        AtlasPage.Timeline -> TimelinePage(storySlug, modifier)
        AtlasPage.Notes -> NotesPage(storySlug, modifier)
        AtlasPage.Marketing -> MarketingPage(storySlug, modifier)
        AtlasPage.Readers -> ReadersPage(storySlug, modifier)
        AtlasPage.Preview -> StoryWorldScreen(SharedPlace(storySlug, isPreview = true), itemId, modifier)
    }
}
