/* Which page of the age check shows, and how the app asks for a result (S1-E16-21; boards H09 and H10). */
package tech.ghemotoc.android.agecheck

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.time.Duration.Companion.milliseconds
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import tech.ghemotoc.core.api.AgeCheckFailure
import tech.ghemotoc.core.database.AgeCheckResult
import tech.ghemotoc.data.AgeCheck
import tech.ghemotoc.data.AgeCheckStart
import tech.ghemotoc.data.AgeProof
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ManualAgeCheck
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.agecheck.AgeCheckFlow
import tech.ghemotoc.ui.agecheck.AgeCheckStep
import tech.ghemotoc.ui.agecheck.AgeCheckWaits
import tech.ghemotoc.ui.agecheck.stepFor

private const val DIDIT_PAGE = "https://verify.example.com/session"

class AgeCheckFlowTest {
    private val asked = AgeCheck(outcome = "ok", canStart = true, needsCheck = true)
    private var answer: DataResult<AgeCheck> = DataResult.Success(asked)
    private var start: AgeCheckStart = AgeCheckStart.Opens(DIDIT_PAGE)
    private var timesAsked = 0

    private val flow = AgeCheckFlow(
        scope = CoroutineScope(Dispatchers.Unconfined),
        read = {
            timesAsked += 1
            answer
        },
        startCheck = { start },
        waits = AgeCheckWaits(between = 1.milliseconds, longest = 5.milliseconds),
    )

    private val step: AgeCheckStep? get() = (flow.state.value.step as? ScreenState.Ready)?.value

    private fun stepOf(check: AgeCheck, hasStarted: Boolean = false, hasWaited: Boolean = false) = stepFor(check, hasStarted, hasWaited)

    @Test
    fun `each answer of the database has a page of its own`() {
        val failed = asked.copy(result = AgeCheckResult.FAILED)
        assertEquals(AgeCheckStep.Ask, stepOf(asked))
        assertEquals(AgeCheckStep.NotFinished, stepOf(asked, hasStarted = true))
        assertEquals(AgeCheckStep.Confirmed(isAdult = true), stepOf(asked.copy(result = AgeCheckResult.V18_OR_OVER)))
        assertEquals(AgeCheckStep.Failed(canAskPerson = true), stepOf(failed.copy(canAskManual = true)))
        assertEquals(AgeCheckStep.WithPerson, stepOf(failed.copy(manualCheck = ManualAgeCheck("open"))))
        assertEquals(AgeCheckStep.NothingToDo, stepOf(asked.copy(canStart = false)))
        assertEquals(AgeCheckStep.NothingToDo, stepOf(AgeCheck(outcome = "signed_out")))
    }

    @Test
    fun `a member confirmed as 13 or over can still start the check for 18 or over`() {
        val teen = asked.copy(result = AgeCheckResult.V13_OR_OVER)
        assertEquals(AgeCheckStep.Ask, stepOf(teen))
        assertEquals(AgeCheckStep.Confirmed(isAdult = false), stepOf(teen, hasStarted = true))
        assertEquals(AgeCheckStep.Confirmed(isAdult = false), stepOf(teen.copy(canStart = false)))
    }

    @Test
    fun `a failed check leads to a document, and says why the last one was not enough`() {
        val failed = asked.copy(result = AgeCheckResult.FAILED, proof = AgeProof(canSend = true))
        assertEquals(AgeCheckStep.ProofNeeded(refusal = null, isDeletedWithout = true), stepOf(failed))
        val refused = failed.copy(manualCheck = ManualAgeCheck("refused", "The date can't be read."))
        assertEquals(AgeCheckStep.ProofNeeded("The date can't be read.", isDeletedWithout = true), stepOf(refused))
        val sent = failed.copy(proof = AgeProof(sentAt = "2026-12-23T10:00:00Z"))
        assertEquals(AgeCheckStep.ProofReceived, stepOf(sent))
    }

    @Test
    fun `a result that takes longer than a minute is still being checked, never failed`() {
        answer = DataResult.Success(asked.copy(isChecking = true, canStart = false))
        flow.look()
        waitFor { it == AgeCheckStep.StillChecking(canStart = false) }
    }

    @Test
    fun `the result shows as soon as it arrives`() {
        answer = DataResult.Success(asked.copy(isChecking = true))
        flow.look()
        answer = DataResult.Success(asked.copy(result = AgeCheckResult.V18_OR_OVER))
        flow.look()
        waitFor { it == AgeCheckStep.Confirmed(isAdult = true) }
    }

    @Test
    fun `starting opens the page of the check once`() {
        flow.look()
        flow.start()
        assertEquals(DIDIT_PAGE, flow.state.value.pageToOpen)
        flow.pageOpened()
        assertNull(flow.state.value.pageToOpen)
        flow.look()
        assertEquals(AgeCheckStep.NotFinished, step)
    }

    @Test
    fun `a check that is not needed has its own page, and other refusals stay beside the button`() {
        flow.look()
        start = AgeCheckStart.Refused(AgeCheckFailure.Error.UNREACHABLE)
        flow.start()
        assertEquals(AgeCheckFailure.Error.UNREACHABLE, flow.state.value.refusal)
        assertEquals(AgeCheckStep.Ask, step)
        assertFalse(flow.state.value.isBusy)

        start = AgeCheckStart.Refused(AgeCheckFailure.Error.NOT_NEEDED)
        flow.start()
        assertEquals(AgeCheckStep.NothingToDo, step)
    }

    @Test
    fun `a lost connection keeps the page that is on screen`() {
        answer = DataResult.Failure(DataProblem.Offline)
        flow.look()
        assertEquals(ScreenState.Problem(DataProblem.Offline), flow.state.value.step)
        answer = DataResult.Success(asked)
        flow.tryAgain()
        answer = DataResult.Failure(DataProblem.Offline)
        flow.look()
        assertEquals(AgeCheckStep.Ask, step)
        assertEquals(3, timesAsked)
    }

    @Test
    fun `the address of the check never reaches a log`() {
        flow.start()
        assertFalse(DIDIT_PAGE in flow.state.value.toString() + start.toString())
    }

    /** Waits until the page [isRight]. */
    private fun waitFor(isRight: (AgeCheckStep?) -> Boolean) = runBlocking {
        withTimeout(2_000) { flow.state.first { isRight((it.step as? ScreenState.Ready)?.value) } }
    }
}
