/*
 * JVM tests for the shared Loading and Could not load rules (APPS-ANDROID-8).
 * They live here because :shared:ui has no JVM target of its own; the rules are plain Kotlin in
 * tech.ghemotoc.ui.state.ScreenStateRules, so the Android unit tests (CI: testDebugUnitTest) run them.
 */
package tech.ghemotoc.android.state

import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.state.LOADING_DELAY_MILLIS
import tech.ghemotoc.ui.state.ProblemLine
import tech.ghemotoc.ui.state.TRIES_BEFORE_REPORT_BUG
import tech.ghemotoc.ui.state.nextFailedTries
import tech.ghemotoc.ui.state.offersReportBug
import tech.ghemotoc.ui.state.offersTryAgain
import tech.ghemotoc.ui.state.problemLineFor
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class ScreenStateRulesTest {
    @Test
    fun theSkeletonWaitsAboutFourTenthsOfASecond() {
        assertEquals(400L, LOADING_DELAY_MILLIS)
    }

    @Test
    fun aMissingOrClosedPageOrAPauseOffersNoTryAgain() {
        assertFalse(offersTryAgain(DataProblem.NotFound))
        assertFalse(offersTryAgain(DataProblem.NotInTheApp))
        assertFalse(offersTryAgain(DataProblem.NotAllowed))
        // A pause ends by itself; pressing again before then can't help (APPS-3d).
        assertFalse(offersTryAgain(DataProblem.Paused))
    }

    @Test
    fun everyOtherProblemOffersTryAgain() {
        val final = setOf(DataProblem.NotFound, DataProblem.NotInTheApp, DataProblem.NotAllowed, DataProblem.Paused)
        val retryable = DataProblem.entries - final
        retryable.forEach { problem -> assertTrue(offersTryAgain(problem), "$problem should offer Try again") }
    }

    @Test
    fun reportABugAppearsOnlyFromTheThirdFailedTry() {
        assertEquals(3, TRIES_BEFORE_REPORT_BUG)
        assertFalse(offersReportBug(DataProblem.ServerError, failedTries = 2))
        assertTrue(offersReportBug(DataProblem.ServerError, failedTries = 3))
        assertTrue(offersReportBug(DataProblem.Unknown, failedTries = 5))
    }

    @Test
    fun noConnectionAndAnEndedSignInNeverAskForABugReport() {
        listOf(DataProblem.Offline, DataProblem.SignedOut, DataProblem.TooMany, DataProblem.NotFound).forEach { problem ->
            assertFalse(offersReportBug(problem, failedTries = 10), "$problem is not a bug")
        }
    }

    @Test
    fun anUnknownProblemSharesTheServerLine() {
        assertEquals(ProblemLine.ServerError, problemLineFor(DataProblem.Unknown))
        assertEquals(ProblemLine.Offline, problemLineFor(DataProblem.Offline))
    }

    @Test
    fun failuresCountUpThroughLoadingAndContentStartsAgain() {
        var tries = 0
        val trip = listOf(
            ScreenState.Loading,
            ScreenState.Problem(DataProblem.ServerError),
            ScreenState.Loading,
            ScreenState.Problem(DataProblem.ServerError),
        )
        trip.forEach { state -> tries = nextFailedTries(tries, state) }
        assertEquals(2, tries)
        assertEquals(0, nextFailedTries(tries, ScreenState.Ready("story")))
        assertEquals(0, nextFailedTries(tries, ScreenState.Empty))
    }
}
