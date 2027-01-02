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
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.stories.StoryListKind

class TabRoutesTest {
    @Test
    fun aTabsFirstScreenBelongsToThatTab() {
        MenuPage.entries.forEach { destination ->
            assertEquals(destination, pageForScreen(destination.rootRoute))
        }
    }

    @Test
    fun aDeeperScreenBelongsToTheTabNamedBeforeTheSlash() {
        assertEquals(MenuPage.Library, pageForScreen("library/shelf"))
    }

    @Test
    fun aScreenOutsideTheTabsHidesTheBottomBar() {
        assertNull(pageForScreen("elsewhere"))
        assertFalse(showsBottomBar("elsewhere"))
    }

    @Test
    fun theBottomBarShowsOnEveryTabScreen() {
        MenuPage.entries.forEach { destination ->
            assertTrue(showsBottomBar(destination.rootRoute))
        }
    }

    @Test
    fun theBottomBarHidesWhileTheKeyboardIsOpen() {
        assertFalse(showsBottomBar(MenuPage.Search.rootRoute, isTyping = true))
    }

    @Test
    fun noScreenYetMeansNoTabAndNoBar() {
        assertNull(pageForScreen(null))
        assertFalse(showsBottomBar(null))
    }

    @Test
    fun tappingTheOpenTabGoesBackToItsFirstScreen() {
        assertEquals(TabTap.BackToTabRoot, tabTapFor(MenuPage.Write, MenuPage.Write))
    }

    @Test
    fun tappingAnotherTabSwitchesTabs() {
        assertEquals(TabTap.SwitchTab, tabTapFor(MenuPage.Profile, MenuPage.Home))
        assertEquals(TabTap.SwitchTab, tabTapFor(MenuPage.Home, null))
    }

    @Test
    fun onAPhoneSearchInboxAndTogetherBelongToHome() {
        val home = listOf(MenuPage.Search, MenuPage.Inbox, MenuPage.Together)
        assertEquals(List(home.size) { TopLevelDestination.Home }, home.map { barTabFor(it) })
        assertEquals(TopLevelDestination.Write, barTabFor(MenuPage.Write))
        assertNull(barTabFor(null))
    }

    @Test
    fun theAppOpensOnHome() {
        assertEquals(MenuPage.Home, MenuPage.start)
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
        AppRoute.Chapter(storySlug = "the-salt-mine-choir", chapterCode = "c-2", atPlace = true),
        AppRoute.Writer(handle = "inkwolf"),
        AppRoute.WriterShelves(handle = "inkwolf"),
        AppRoute.StoryList(StoryListKind.Writer, "inkwolf"),
        AppRoute.StoryList(StoryListKind.Trending),
        AppRoute.StoryList(StoryListKind.Popular),
        AppRoute.StoryList(StoryListKind.Popular, "SE"),
        AppRoute.StoryList(StoryListKind.Genre, "cookery"),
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
        AppRoute.FinishAccount,
        AppRoute.FirstChoices,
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
        AppRoute.Series(seriesSlug = "under-slanic"),
        AppRoute.StorySettings(storySlug = "salt"),
        AppRoute.StoryLanguages(storySlug = "salt"),
        AppRoute.TranslationChapters(editionSlug = "sare"),
        AppRoute.TranslateChapter(chapterCode = "c-1"),
        AppRoute.ChapterHistory(chapterCode = "c-1"),
        AppRoute.StoryStats(),
        AppRoute.StoryStats(storySlug = "salt"),
        AppRoute.WritingDays,
        AppRoute.ReadingDays,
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
        val screenRoute = pushedScreenRoute(MenuPage.Library, AppRoute.Writer(handle = "inkwolf"))
        assertEquals("library/screen/writer%2Finkwolf", screenRoute)
        assertEquals(MenuPage.Library, pageForScreen(screenRoute))
        assertTrue(showsBottomBar(MenuPage.Library.pushedScreenPattern))
    }

    @Test
    fun aTabletKeepsItsMenuBesideAChatAThreadAndTheEditorButNotBesideAChapterOrLogIn() {
        val pattern = MenuPage.Home.pushedScreenPattern
        listOf(AppRoute.Chat("inkwolf"), AppRoute.Thread(12), AppRoute.ChapterEditor("c-1"), AppRoute.TranslateChapter("c-1")).forEach { route ->
            assertTrue(showsSideMenu(pattern, route.key))
            assertFalse(showsBottomBar(pattern, route.key))
        }
        listOf(AppRoute.Chapter("salt", "c-2"), AppRoute.LogIn, AppRoute.Join).forEach { route ->
            assertFalse(showsSideMenu(pattern, route.key))
        }
    }

    @Test
    fun aThreadOrAChatIsMarkedUnderItsOwnPageWhereverItWasOpened() {
        assertEquals(MenuPage.Together, menuMarkFor(MenuPage.Home, AppRoute.Thread(12)))
        assertEquals(MenuPage.Together, menuMarkFor(MenuPage.Inbox, AppRoute.Space("fantasy")))
        assertEquals(MenuPage.Inbox, menuMarkFor(MenuPage.Profile, AppRoute.Chat("inkwolf")))
        assertEquals(MenuPage.Search, menuMarkFor(MenuPage.Library, AppRoute.Search))
        assertEquals(MenuPage.Search, menuMarkFor(MenuPage.Search, AppRoute.Story("salt")))
        assertEquals(MenuPage.Library, menuMarkFor(MenuPage.Library, route = null))
    }

    @Test
    fun `settings marks no page and a visitor has no page for members`() {
        assertEquals(null, menuMarkFor(MenuPage.Home, AppRoute.Settings))
        assertEquals(null, menuMarkFor(MenuPage.Profile, AppRoute.SettingsPart(SettingsPage.Language)))
        assertEquals(listOf(listOf(MenuPage.Home, MenuPage.Search), listOf(MenuPage.Library, MenuPage.Write)), menuPairsFor(isVisitor = true))
    }

    @Test
    fun theReaderTakesTheWholePhoneAndAStoryPageDoesNot() {
        val pattern = MenuPage.Home.pushedScreenPattern
        assertFalse(showsBottomBar(pattern, AppRoute.Chapter(storySlug = "salt", chapterCode = "c-2").key))
        assertTrue(showsBottomBar(pattern, AppRoute.Story(storySlug = "salt").key))
    }

    @Test
    fun `a screen that takes the whole phone for a while hides the bar only under itself`() {
        val pattern = MenuPage.Write.pushedScreenPattern
        val series = AppRoute.StorySeries(storySlug = "salt").key
        assertTrue(showsBottomBar(pattern, series))
        assertFalse(showsBottomBar(pattern, series, wholeScreenKey = series))
        assertTrue(showsBottomBar(pattern, AppRoute.Atlas("salt").key, wholeScreenKey = series))
        assertTrue(showsBottomBar(MenuPage.Write.rootRoute, routeKey = null, wholeScreenKey = series))
    }

    @Test
    fun theFormsAroundAnAccountTakeTheWholePhone() {
        val pattern = MenuPage.Profile.pushedScreenPattern
        listOf(AppRoute.LogIn, AppRoute.Join, AppRoute.FinishJoining, AppRoute.FinishAccount, AppRoute.FirstChoices, AppRoute.AgeCheck, AppRoute.AskParent).forEach { form ->
            assertFalse(showsBottomBar(pattern, form.key), form.key)
        }
    }
}
