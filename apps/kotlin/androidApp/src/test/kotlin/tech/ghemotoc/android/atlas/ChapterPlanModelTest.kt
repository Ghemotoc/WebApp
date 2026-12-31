/* How the plan of a chapter saves, and what counts as a number (S1-E16-41). */
package tech.ghemotoc.android.atlas

import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.android.pictures.PlanAccount
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.PlanChange
import tech.ghemotoc.ui.atlas.ChapterPlanModel
import tech.ghemotoc.ui.atlas.sortValueFrom
import tech.ghemotoc.ui.atlas.sortValueText
import tech.ghemotoc.ui.atlas.wordTargetFrom

@OptIn(ExperimentalCoroutinesApi::class)
class ChapterPlanModelTest {
    private val account = PlanAccount()

    @BeforeTest
    fun useTheTestClock() = Dispatchers.setMain(StandardTestDispatcher())

    @AfterTest
    fun giveTheClockBack() = Dispatchers.resetMain()

    private fun TestScope.openPlan(): ChapterPlanModel {
        val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
        return ChapterPlanModel(backend, "c4").also { advanceUntilIdle() }
    }

    private fun savedSummary() = account.plan.getValue("summary").toString().trim('"')

    @Test
    fun `what happens saves a moment after the last letter`() = runTest {
        val model = openPlan()
        model.writeSummary("The lift")
        advanceTimeBy(900)
        model.writeSummary("The lift stops.")
        advanceTimeBy(900)
        assertEquals(false, savedSummary() == "The lift", "Nothing goes out while the writer types.")
        advanceUntilIdle()
        assertEquals("The lift stops.", savedSummary())
    }

    @Test
    fun `closing the plan saves at once`() = runTest {
        val model = openPlan()
        model.writeSummary("The lift stops.")
        model.saveNow()
        advanceTimeBy(1)
        assertEquals("The lift stops.", savedSummary())
    }

    @Test
    fun `two quick picks end with the last one`() = runTest {
        val model = openPlan()
        model.change(PlanChange.Status("revising")) { copy(status = "revising") }
        model.change(PlanChange.Status("done")) { copy(status = "done") }
        assertEquals("done", model.loader.content?.plan?.status)
        advanceUntilIdle()
        assertEquals("done", model.loader.content?.plan?.status)
        assertEquals("\"done\"", account.plan.getValue("planning_status").toString())
    }

    @Test
    fun `a pick that didn't save goes back, and typed words stay`() = runTest {
        val model = openPlan()
        account.isOffline = true
        model.writeSummary("The lift stops.")
        model.change(PlanChange.Status("done")) { copy(status = "done") }
        advanceUntilIdle()
        assertEquals("drafting", model.loader.content?.plan?.status)
        assertEquals("The lift stops.", model.summary.value)
        assertNotNull(model.saving.value.failure)
        account.isOffline = false
        model.saveNow()
        advanceUntilIdle()
        assertEquals("The lift stops.", savedSummary())
    }

    @Test
    fun `a word target is read the way people write numbers`() {
        assertEquals(2000, wordTargetFrom("2 000"))
        assertEquals(2000, wordTargetFrom("2.000"))
        assertEquals(2000, wordTargetFrom("2,000"))
        assertNull(wordTargetFrom("0"))
        assertNull(wordTargetFrom("-5"))
        assertNull(wordTargetFrom("two"))
        assertNull(wordTargetFrom("1000001"))
    }

    @Test
    fun `a sort value takes a comma and shows no empty decimals`() {
        assertEquals(3.5, sortValueFrom("3,5"))
        assertNull(sortValueFrom("NaN"))
        assertNull(sortValueFrom("spring"))
        assertEquals("4", sortValueText(4.0))
        assertEquals("3.5", sortValueText(3.5))
    }
}
