/* The rules of a class: its code, its contest's days and its points (S1-E16-25). */
package tech.ghemotoc.android.classes

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.classes.ChapterPointsAnswer
import tech.ghemotoc.ui.classes.ClassProblem
import tech.ghemotoc.ui.classes.ContestPhase
import tech.ghemotoc.ui.classes.ContestTime
import tech.ghemotoc.ui.classes.GivingAnswer
import tech.ghemotoc.ui.classes.PointNote
import tech.ghemotoc.ui.classes.RunningContest
import tech.ghemotoc.ui.classes.classProblemFor
import tech.ghemotoc.ui.classes.contestTime
import tech.ghemotoc.ui.classes.hasButton
import tech.ghemotoc.ui.classes.leftAfter
import tech.ghemotoc.ui.classes.mostToGive
import tech.ghemotoc.ui.classes.tidyCode

private fun points(json: String): ChapterPointsAnswer = DataJson.decodeFromString(ChapterPointsAnswer.serializer(), json)

class ClassRulesTest {
    @Test
    fun `a code typed with spaces or pasted as a link is the same code`() {
        assertEquals("AB12CD34", tidyCode(" AB12 CD34 "))
        assertEquals("AB12CD34", tidyCode("https://example.org/class/AB12CD34?from=qr"))
    }

    @Test
    fun `a contest says when it opens, when it closes and when a teacher is choosing`() {
        fun time(phase: ContestPhase, isToday: Boolean = false) =
            contestTime(RunningContest(id = "c", name = "Spring", endsAt = "2027-01-14T21:59:59Z", phase = phase)) { isToday }
        assertEquals(ContestTime.Opens, time(ContestPhase.Upcoming))
        assertEquals(ContestTime.Closes, time(ContestPhase.Open))
        assertEquals(ContestTime.ClosesToday, time(ContestPhase.Open, isToday = true))
        assertEquals(ContestTime.Judging, time(ContestPhase.Judging))
    }

    @Test
    fun `nobody gives more than a chapter takes or than they have left`() {
        assertEquals(3, mostToGive(GivingAnswer(budget = 10, left = 6, cap = 3)))
        assertEquals(1, mostToGive(GivingAnswer(budget = 10, left = 1, cap = 3)))
        // The two points already on this chapter can be moved, so they count as left.
        val moving = GivingAnswer(budget = 10, left = 0, cap = 3, given = 2)
        assertEquals(2, mostToGive(moving))
        assertEquals(1, leftAfter(moving, picked = 1))
    }

    @Test
    fun `a chapter has a button only for the ones who can do or read something`() {
        assertTrue(points("""{"role":"classmate","giving":{"can_give":true,"cap":3,"left":4}}""").hasButton())
        assertFalse(points("""{"role":"classmate","giving":{"can_give":false}}""").hasButton())
        assertFalse(points("""{"role":"writer","received":{"total":0,"notes":[]},"teacher":null}""").hasButton())
        assertTrue(points("""{"role":"writer","received":{"total":2,"notes":[]}}""").hasButton())
        assertFalse(points("""{"role":"teacher","teacher_locked":true}""").hasButton())
        assertTrue(points("""{"role":"teacher","teacher_max":10}""").hasButton())
    }

    @Test
    fun `the writer gets the notes and the teacher only their number`() {
        val writer = points("""{"role":"writer","received":{"total":3,"notes":[{"id":"n1","note":"The ending"}]}}""")
        assertEquals(listOf(PointNote("n1", "The ending")), writer.received?.noteList)
        assertEquals(emptyList(), points("""{"role":"teacher","received":{"total":3,"notes":2}}""").received?.noteList)
    }

    @Test
    fun `a refusal is told in its own words, and an unknown one by its kind`() {
        assertEquals(ClassProblem.PointsBudget, classProblemFor(DataResult.Failure(DataProblem.Refused, "points:budget")))
        assertEquals(ClassProblem.NotActive, classProblemFor(DataResult.Failure(DataProblem.NotAllowed, "something:new")))
        assertEquals(ClassProblem.Unreachable, classProblemFor(DataResult.Failure(DataProblem.Offline)))
    }
}
