/* When a Library page loads, refreshes and forgets (APPS-LIB-1). */
package tech.ghemotoc.android.library

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.library.LibraryPageLoader

class LibraryPageLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.Checking)
    private var answer: suspend () -> DataResult<String> = { DataResult.Success("first") }
    private var timesRead = 0
    private val loader = LibraryPageLoader(scope, signIn, whenSignedOut = ScreenState.Ready("visitor")) {
        timesRead++
        answer()
    }

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a visitor's page asks the database nothing`() {
        assertEquals(ScreenState.Loading, loader.state.value)
        signIn.value = SignInState.SignedOut
        loader.refresh()
        assertEquals(ScreenState.Ready("visitor"), loader.state.value)
        assertFalse(loader.isRefreshing.value)
        assertEquals(0, timesRead)
    }

    @Test
    fun `coming back offline keeps the page, pulling down says there is no connection`() {
        signIn.value = SignInState.SignedIn
        answer = { offline }
        loader.refreshQuietly()
        assertEquals(ScreenState.Ready("first"), loader.state.value)
        loader.refresh()
        assertEquals(ScreenState.Problem(offline.problem), loader.state.value)
    }

    @Test
    fun `a change reads the page again, in place of a load that began before it`() {
        signIn.value = SignInState.SignedIn
        val slow = CompletableDeferred<Unit>()
        answer = {
            slow.await()
            DataResult.Success("before the change")
        }
        loader.refreshQuietly()
        answer = { DataResult.Success("after the change") }
        loader.reloadAfterChange()
        slow.complete(Unit)
        assertEquals(ScreenState.Ready("after the change"), loader.state.value)
    }

    @Test
    fun `signing out during a load never brings the member's page back`() {
        val slow = CompletableDeferred<Unit>()
        answer = {
            slow.await()
            DataResult.Success("member")
        }
        signIn.value = SignInState.SignedIn
        signIn.value = SignInState.SignedOut
        slow.complete(Unit)
        assertEquals(ScreenState.Ready("visitor"), loader.state.value)
    }
}
