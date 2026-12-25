/*
 * The pictures of the Story Atlas, what readers see of it, and Series (S1-E16-28).
 * Who calls it: ScreenPicturesTest, over answers/atlas-pages.json, which is written by hand.
 * What it calls next: nothing; it only lists what to open.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

/** The writer's story with an Atlas, which is also the first book of a series. */
private const val WRITTEN = "sample-5"

/** A story in no series yet. */
private const val ON_ITS_OWN = "sample-20"

/** A story by somebody else whose writer shares part of the Atlas. */
private const val READ = "sample-1"

private const val MIRA = "c1"
private const val BLOCK = "e1"

private fun atlas(page: AtlasPage, itemId: String? = null): Shot =
    Shot("atlas-${page.pageName}", TopLevelDestination.Write, AppRoute.Atlas(WRITTEN, page, itemId))

/** Every page of the Atlas and Series with their windows. */
internal fun atlasShots(): List<Shot> = writerShots() + windowsOfTheAtlas() + storyWorldShots() + seriesShots() + onTablet()

/** The Atlas and Series beside a tablet's menu. */
private fun onTablet(): List<Shot> = listOf(
    atlas(AtlasPage.Home),
    atlas(AtlasPage.Character, MIRA),
    atlas(AtlasPage.Characters).copy(name = "window-new-character", taps = listOf("New character")),
    Shot("story-world", route = AppRoute.StoryWorld(READ)),
    Shot("series", TopLevelDestination.Write, AppRoute.StorySeries(WRITTEN)),
    Shot("series-new", TopLevelDestination.Write, AppRoute.StorySeries(ON_ITS_OWN)),
).map { it.copy(name = "tablet-${it.name}", device = Device.Tablet) }

private fun writerShots(): List<Shot> {
    val home = atlas(AtlasPage.Home)
    val character = atlas(AtlasPage.Character, MIRA)
    return listOf(
        home,
        home.copy(name = "atlas-home-night", device = Device.PhoneNight),
        home.copy(name = "atlas-home-ro-large", language = "ro", textSize = LARGEST),
        atlas(AtlasPage.Characters),
        character,
        character.copy(name = "atlas-character-foot", scrolledTo = "Add a relationship"),
        character.copy(name = "atlas-character-ro-large", language = "ro", textSize = LARGEST),
        atlas(AtlasPage.World),
        atlas(AtlasPage.Entry, BLOCK),
        atlas(AtlasPage.Storyline),
        atlas(AtlasPage.Storyline).copy(name = "atlas-storyline-ro", language = "ro"),
        atlas(AtlasPage.Timeline),
        atlas(AtlasPage.Notes),
        atlas(AtlasPage.Notes).copy(name = "atlas-notes-large", textSize = LARGEST),
    )
}

private fun windowsOfTheAtlas(): List<Shot> = listOf(
    atlas(AtlasPage.Characters).copy(name = "window-new-character", taps = listOf("New character")),
    atlas(AtlasPage.Character, MIRA).copy(name = "window-relationship", taps = listOf("Add a relationship")),
    atlas(AtlasPage.Entry, BLOCK).copy(name = "window-entry", taps = listOf("More for The block on Strada Fabricii", "Edit")),
    atlas(AtlasPage.Entry, BLOCK).copy(name = "window-entry-delete", taps = listOf("More for The block on Strada Fabricii", "Delete entry")),
    atlas(AtlasPage.Storyline).copy(name = "window-new-act", taps = listOf("New act")),
    atlas(AtlasPage.Timeline).copy(name = "window-new-event", taps = listOf("New event")),
)

/** The readers' side: the row's page, one character and one entry, and a story that shares nothing. */
private fun storyWorldShots(): List<Shot> {
    val world = Shot("story-world", route = AppRoute.StoryWorld(READ))
    return listOf(
        world,
        world.copy(name = "story-world-night", device = Device.PhoneNight),
        world.copy(name = "story-world-ro-large", language = "ro", textSize = LARGEST),
        world.copy(name = "story-world-places", taps = listOf("World")),
        world.copy(name = "story-world-timeline", taps = listOf("Timeline")),
        world.copy(name = "story-world-map", taps = listOf("Map")),
        Shot("story-world-character", route = AppRoute.StoryWorld(READ, MIRA)),
        Shot("story-world-entry", route = AppRoute.StoryWorld(READ, BLOCK)),
        Shot("story-world-not-shared", route = AppRoute.StoryWorld("not-shared")),
    )
}

private fun seriesShots(): List<Shot> {
    val series = Shot("series", TopLevelDestination.Write, AppRoute.StorySeries(WRITTEN))
    val new = Shot("series-new", TopLevelDestination.Write, AppRoute.StorySeries(ON_ITS_OWN))
    val adding = listOf("Add a story", "The Glass Harbour", "Add as book 3")
    return listOf(
        series,
        series.copy(name = "window-add-story", taps = adding.take(2)),
        series.copy(name = "series-join-same", taps = adding),
        series.copy(name = "series-join-others", taps = adding + "Next"),
        new,
        new.copy(name = "series-new-ro-large", language = "ro", textSize = LARGEST),
    )
}
