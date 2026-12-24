/*
 * What the Continue reading strip offers and where it stays away (APPS-HUB-9).
 */
package tech.ghemotoc.android.continuing

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.frame.stripScreenFor
import tech.ghemotoc.android.home.memberDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper
import tech.ghemotoc.ui.continuing.StripScreen
import tech.ghemotoc.ui.continuing.hasRoomForContinueStrip
import tech.ghemotoc.ui.continuing.showsContinueStrip
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val STORY = "salt"

class ContinueStripRulesTest {
    private fun showsOn(route: AppRoute) = hasRoomForContinueStrip(StripScreen.Pushed(route), STORY)

    @Test
    fun `it is off everywhere, because Continue is a card on Home`() {
        val tabs = TopLevelDestination.entries.map { StripScreen.Tab(it) }
        val shown = (tabs + StripScreen.SearchTab).filter { showsContinueStrip(it, STORY) }
        assertEquals(emptyList(), shown)
    }

    @Test
    fun `it has room on every tab but Home, which has its own Continue card`() {
        val tabs = TopLevelDestination.entries.filter { hasRoomForContinueStrip(StripScreen.Tab(it), STORY) }
        assertEquals(TopLevelDestination.entries - TopLevelDestination.Home, tabs)
        assertTrue(hasRoomForContinueStrip(StripScreen.SearchTab, STORY))
    }

    @Test
    fun `a story's own page has Continue already, another story's page has the strip`() {
        assertFalse(showsOn(AppRoute.Story(STORY)))
        assertTrue(showsOn(AppRoute.Story("poppy")))
    }

    @Test
    fun `it stays away from the reader, the editor and forms`() {
        val away = listOf(
            AppRoute.Chapter("poppy", "c-1"),
            AppRoute.ChapterEditor("c-1"),
            AppRoute.EditShelf("1"),
            AppRoute.LogIn,
            AppRoute.Join,
            AppRoute.FinishJoining,
            AppRoute.SettingsPart(SettingsPage.EditProfile),
            AppRoute.SettingsPart(SettingsPage.DeleteAccount),
        )
        assertEquals(emptyList(), away.filter(::showsOn))
        assertTrue(showsOn(AppRoute.Settings))
        assertTrue(showsOn(AppRoute.Classics))
    }

    @Test
    fun `the frame names the open screen`() {
        val library = TopLevelDestination.Library
        assertEquals(StripScreen.Tab(library), stripScreenFor(library, routeKey = null))
        assertEquals(StripScreen.Pushed(AppRoute.Browse), stripScreenFor(library, AppRoute.Browse.key))
        assertNull(stripScreenFor(openTab = null, routeKey = null))
    }
}

class ContinueReadingKeeperTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = memberDatabase()
    private val keeper = ContinueReadingKeeper(scope, signIn, database)

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a member gets the story they are in`() {
        assertEquals(STORY, keeper.page?.story?.slug)
    }

    @Test
    fun `signing out forgets the story and asks nothing for the visitor`() {
        database.asked.clear()
        signIn.value = SignInState.SignedOut
        assertNull(keeper.page)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `a member who has begun nothing has no strip`() {
        database.answers["my_discover_cards"] = """{"continue_reading":null}"""
        keeper.refreshQuietly()
        assertNull(keeper.page)
    }

    @Test
    fun `a lost connection keeps the story on the strip`() {
        database.problems["my_discover_cards"] = DataProblem.Offline
        keeper.refreshQuietly()
        assertEquals(STORY, keeper.page?.story?.slug)
    }
}
