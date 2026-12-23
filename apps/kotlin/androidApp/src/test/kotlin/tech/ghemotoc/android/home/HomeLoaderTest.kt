/*
 * When Home loads, refreshes and forgets (APPS-HUB-1).
 * Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.home

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.home.HomeContent
import tech.ghemotoc.ui.home.HomeLoader
import tech.ghemotoc.ui.home.HomeRepository

class HomeLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.Checking)
    private val database = memberDatabase()
    private val loader = HomeLoader(scope, signIn, HomeRepository(database), interfaceLanguage = "en")

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `nothing is asked while the saved session is still being read`() {
        loader.refresh()
        loader.refreshQuietly()
        assertEquals(ScreenState.Loading, loader.state.value)
        assertFalse(loader.isRefreshing.value)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `signing out replaces the member's page with the visitor's`() {
        signIn.value = SignInState.SignedIn
        assertIs<HomeContent.Member>(content())
        signIn.value = SignInState.SignedOut
        assertIs<HomeContent.Visitor>(content())
    }

    @Test
    fun `signing out with no connection leaves nothing of the member's page`() {
        signIn.value = SignInState.SignedIn
        database.problems["trending"] = DataProblem.Offline
        signIn.value = SignInState.SignedOut
        assertEquals(ScreenState.Problem(DataProblem.Offline), loader.state.value)
    }

    @Test
    fun `coming back to Home brings newer content`() {
        signIn.value = SignInState.SignedIn
        database.answers["following"] = listJson("fox")
        loader.refreshQuietly()
        assertEquals(listOf("fox"), assertIs<HomeContent.Member>(content()).newChapters.map { it.slug })
    }

    @Test
    fun `coming back with no connection keeps the page`() {
        signIn.value = SignInState.SignedIn
        database.problems["following"] = DataProblem.Offline
        loader.refreshQuietly()
        assertIs<HomeContent.Member>(content())
    }

    @Test
    fun `pulling down with no connection says so, and trying again recovers`() {
        signIn.value = SignInState.SignedIn
        database.problems["following"] = DataProblem.Offline
        loader.refresh()
        assertEquals(ScreenState.Problem(DataProblem.Offline), loader.state.value)
        assertFalse(loader.isRefreshing.value)
        database.problems.clear()
        loader.tryAgain()
        assertIs<HomeContent.Member>(content())
    }

    /** The content on screen; fails when the state is anything else. */
    private fun content(): HomeContent = assertIs<ScreenState.Ready<HomeContent>>(loader.state.value).value
}
