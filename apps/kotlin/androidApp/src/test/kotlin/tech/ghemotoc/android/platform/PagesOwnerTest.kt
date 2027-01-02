/*
 * When the open pages have to go with the member they belong to (S1-E16-92).
 */
package tech.ghemotoc.android.platform

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.android.search.FakeNotes
import tech.ghemotoc.data.AccountHere
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.platform.PagesOwner
import tech.ghemotoc.ui.search.RecentSearches

private val LIA = AccountHere.Member("lia")
private val MARA = AccountHere.Member("mara")

/** A phone on which people come and go. */
private class SharedPhone(override val accountHere: MutableStateFlow<AccountHere>) : SessionRepository {
    override val signInState: Flow<SignInState> = MutableStateFlow(SignInState.Checking)

    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}

class PagesOwnerTest {
    private val scope = CoroutineScope(Dispatchers.Unconfined + Job())
    private val notes = FakeNotes()
    private var closed = 0

    /** Starts the app with [first] and follows the owner. */
    private fun start(first: AccountHere): MutableStateFlow<AccountHere> {
        val here = MutableStateFlow(first)
        scope.launch { PagesOwner(SharedPhone(here), notes).leaves.collect { closed += 1 } }
        return here
    }

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `logging out closes the pages and forgets the searches`() {
        val here = start(LIA)
        RecentSearches(notes).add("salt")
        here.value = AccountHere.Nobody
        assertEquals(1, closed)
        assertEquals(emptyList(), RecentSearches(notes).terms.value)
    }

    @Test
    fun `a lost connection closes nothing`() {
        val here = start(LIA)
        here.value = AccountHere.Unknown
        here.value = LIA
        assertEquals(0, closed)
    }

    @Test
    fun `another member after a lost connection finds nothing of the first`() {
        val here = start(LIA)
        here.value = AccountHere.Unknown
        here.value = MARA
        assertEquals(1, closed)
    }

    @Test
    fun `a visitor who logs in keeps the page`() {
        val here = start(AccountHere.Nobody)
        here.value = LIA
        assertEquals(0, closed)
    }

    @Test
    fun `an app that opens again without its member closes what the phone brought back`() {
        start(LIA)
        start(AccountHere.Nobody)
        assertEquals(1, closed)
    }

    @Test
    fun `an app stopped halfway through a log-out closes the pages at the next start`() {
        val stopped = scope.launch(start = CoroutineStart.LAZY) {
            PagesOwner(SharedPhone(MutableStateFlow(AccountHere.Nobody)), notes).leaves.collect { awaitCancellation() }
        }
        start(LIA)
        stopped.start()
        stopped.cancel()
        start(AccountHere.Nobody)
        assertEquals(1, closed)
    }

    @Test
    fun `the member's key is never written out`() = assertFalse("lia" in LIA.toString())
}
