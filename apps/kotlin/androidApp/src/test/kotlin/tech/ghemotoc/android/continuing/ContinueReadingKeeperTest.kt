/*
 * Which story a tablet's menu offers to continue (APPS-HUB-9; S1-E16-18g).
 */
package tech.ghemotoc.android.continuing

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.home.memberDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper

private const val STORY = "salt"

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
    fun `a member who has begun nothing has no story to continue`() {
        database.answers["my_discover_cards"] = """{"continue_reading":null}"""
        keeper.refreshQuietly()
        assertNull(keeper.page)
    }

    @Test
    fun `a lost connection keeps the story in the menu`() {
        database.problems["my_discover_cards"] = DataProblem.Offline
        keeper.refreshQuietly()
        assertEquals(STORY, keeper.page?.story?.slug)
    }

    @Test
    fun `an app opened without internet gets its story once Home has loaded`() {
        database.problems["my_discover_cards"] = DataProblem.Offline
        val late = ContinueReadingKeeper(scope, signIn, database)
        assertNull(late.page)
        database.problems.clear()
        late.catchUp()
        assertEquals(STORY, late.page?.story?.slug)
    }

    @Test
    fun `a story that is known already is not asked for again`() {
        database.asked.clear()
        keeper.catchUp()
        assertEquals(emptyList(), database.asked)
    }
}
