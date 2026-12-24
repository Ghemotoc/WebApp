/*
 * Tests for the Android frame's routing rules (APPS-ANDROID-1).
 * Run with `./gradlew :androidApp:testDebugUnitTest`; CI runs it in apps.yml.
 */
package tech.ghemotoc.android.frame

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.stories.StoryListKind

class TabRoutesTest {
    @Test
    fun aTabsFirstScreenBelongsToThatTab() {
        TopLevelDestination.entries.forEach { destination ->
            assertEquals(destination, tabForScreen(destination.rootRoute))
        }
    }

    @Test
    fun aDeeperScreenBelongsToTheTabNamedBeforeTheSlash() {
        assertEquals(TopLevelDestination.Library, tabForScreen("library/shelf"))
    }

    @Test
    fun aScreenOutsideTheTabsHidesTheBottomBar() {
        assertNull(tabForScreen("elsewhere"))
        assertFalse(showsBottomBar("elsewhere"))
    }

    @Test
    fun theBottomBarShowsOnEveryTabScreen() {
        TopLevelDestination.entries.forEach { destination ->
            assertTrue(showsBottomBar(destination.rootRoute))
        }
    }

    @Test
    fun noScreenYetMeansNoTabAndNoBar() {
        assertNull(tabForScreen(null))
        assertFalse(showsBottomBar(null))
    }

    @Test
    fun tappingTheOpenTabGoesBackToItsFirstScreen() {
        assertEquals(TabTap.BackToTabRoot, tabTapFor(TopLevelDestination.Write, TopLevelDestination.Write))
    }

    @Test
    fun tappingAnotherTabSwitchesTabs() {
        assertEquals(TabTap.SwitchTab, tabTapFor(TopLevelDestination.Profile, TopLevelDestination.Home))
        assertEquals(TabTap.SwitchTab, tabTapFor(TopLevelDestination.Home, null))
    }

    @Test
    fun theAppOpensOnHome() {
        assertEquals(TopLevelDestination.Home, TopLevelDestination.start)
    }
}

/** Each tab's name comes from the generated resource named after its locale key. */
class TabLabelResourceTest {
    @Test
    fun everyTabsNameResourceMatchesItsLocaleKey() {
        TopLevelDestination.entries.forEach { destination ->
            // The generated name is the key with ":" and "." turned into "__" (APPS-2b).
            val expectedName = destination.labelKey.replace(":", "__").replace(".", "__")
            assertEquals(expectedName, tabLabelResource(destination).key)
        }
    }
}

/** Shared screens pushed with AppNavigator (APPS-ANDROID-2). */
class PushedScreenTest {
    private val sampleRoutes = listOf(
        AppRoute.Story(storySlug = "the-salt-mine-choir"),
        AppRoute.StoryContents(storySlug = "the-salt-mine-choir"),
        AppRoute.Chapter(storySlug = "the-salt-mine-choir", chapterCode = "c-2"),
        AppRoute.Writer(handle = "inkwolf"),
        AppRoute.WriterShelves(handle = "inkwolf"),
        AppRoute.StoryList(StoryListKind.Writer, "inkwolf"),
        AppRoute.StoryList(StoryListKind.Trending),
        AppRoute.StoryList(StoryListKind.Category, "poetry"),
        AppRoute.StoryList(StoryListKind.Tag, "50% salt/pepper %2F"),
        AppRoute.StoryList(StoryListKind.Classics, language = "ro"),
        AppRoute.Browse,
        AppRoute.Classics,
        AppRoute.Search,
        AppRoute.Settings,
        AppRoute.LogIn,
        AppRoute.Join,
        AppRoute.FinishJoining,
        AppRoute.AgeCheck,
        AppRoute.AskParent,
        AppRoute.Shelf(shelfId = "7d0c"),
        AppRoute.EditShelf(shelfId = "7d0c"),
        AppRoute.LibraryList(listName = "saved"),
        AppRoute.Following,
        AppRoute.HelpTopic(topic = "Writing & rights"),
        AppRoute.HelpPage(entryKey = "schedule-a-chapter"),
        AppRoute.SupportRequest(number = 1042),
        AppRoute.LegalDocument(slug = "privacy"),
        AppRoute.Atlas(storySlug = "salt"),
        AppRoute.Atlas(storySlug = "salt", page = AtlasPage.Character, itemId = "c-1"),
        AppRoute.StoryWorld(storySlug = "salt"),
        AppRoute.StoryWorld(storySlug = "salt", itemId = "c-1"),
        AppRoute.StorySeries(storySlug = "salt"),
    ) + SettingsPage.entries.map { AppRoute.SettingsPart(it) }

    @Test
    fun everyRouteComesBackFromItsKey() {
        sampleRoutes.forEach { route -> assertEquals(route, AppRoute.fromKey(route.key)) }
    }

    @Test
    fun anUnknownOrIncompleteKeyGivesNoRoute() {
        assertNull(AppRoute.fromKey("poem/1"))
        assertNull(AppRoute.fromKey("chapter/only-one-part"))
        assertNull(AppRoute.fromKey("story/"))
        assertNull(AppRoute.fromKey("stories/unknown/-"))
        assertNull(AppRoute.fromKey("stories/trending"))
        assertNull(AppRoute.fromKey("browse/1"))
        assertNull(AppRoute.fromKey("join/now"))
        assertNull(AppRoute.fromKey("settings/no-such-page"))
        assertNull(AppRoute.fromKey("shelf"))
        assertNull(AppRoute.fromKey("atlas/salt/no-such-page"))
        assertNull(AppRoute.fromKey("story-world"))
        assertNull(AppRoute.fromKey("shelf/one/two"))
        assertNull(AppRoute.fromKey(""))
    }

    @Test
    fun aPushedScreenBelongsToItsTabAndKeepsTheBar() {
        val screenRoute = pushedScreenRoute(TopLevelDestination.Library, AppRoute.Writer(handle = "inkwolf"))
        assertEquals("library/screen/writer%2Finkwolf", screenRoute)
        assertEquals(TopLevelDestination.Library, tabForScreen(screenRoute))
        assertTrue(showsBottomBar(TopLevelDestination.Library.pushedScreenPattern))
    }

    @Test
    fun theReaderTakesTheWholePhoneAndAStoryPageDoesNot() {
        val pattern = TopLevelDestination.Home.pushedScreenPattern
        assertFalse(showsBottomBar(pattern, AppRoute.Chapter(storySlug = "salt", chapterCode = "c-2").key))
        assertTrue(showsBottomBar(pattern, AppRoute.Story(storySlug = "salt").key))
    }

    @Test
    fun `a screen that takes the whole phone for a while hides the bar only under itself`() {
        val pattern = TopLevelDestination.Write.pushedScreenPattern
        val series = AppRoute.StorySeries(storySlug = "salt").key
        assertTrue(showsBottomBar(pattern, series))
        assertFalse(showsBottomBar(pattern, series, wholeScreenKey = series))
        assertTrue(showsBottomBar(pattern, AppRoute.Atlas("salt").key, wholeScreenKey = series))
        assertTrue(showsBottomBar(TopLevelDestination.Write.rootRoute, routeKey = null, wholeScreenKey = series))
    }

    @Test
    fun theFormsAroundAnAccountTakeTheWholePhone() {
        val pattern = TopLevelDestination.Profile.pushedScreenPattern
        listOf(AppRoute.LogIn, AppRoute.Join, AppRoute.FinishJoining, AppRoute.AgeCheck, AppRoute.AskParent).forEach { form ->
            assertFalse(showsBottomBar(pattern, form.key), form.key)
        }
    }
}
