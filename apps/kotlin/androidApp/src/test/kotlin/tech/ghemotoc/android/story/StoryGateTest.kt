/*
 * Who is asked before a work for adults opens, and the words the record keeps (APPS-HUB-2).
 */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.story.GateQuestion
import tech.ghemotoc.ui.story.MarkedText
import tech.ghemotoc.ui.story.VisitAnswers
import tech.ghemotoc.ui.story.gateFor
import tech.ghemotoc.ui.story.shownAcceptance
import tech.ghemotoc.ui.story.splitMarked
import tech.ghemotoc.ui.story.viewLine

class StoryGateTest {
    private val mature = storyPage().copy(matureGate = "answer")
    private val historical = mature.copy(historicalDocument = historicalDocument)

    @Test
    fun `a story with no gate opens at once`() {
        assertNull(gateFor(storyPage(), isMember = false, VisitAnswers()))
    }

    @Test
    fun `a visitor answers once until the app closes`() {
        val visit = VisitAnswers()
        assertEquals(GateQuestion.ANSWER, gateFor(mature, isMember = false, visit))
        visit.remember(isHistorical = false)
        assertNull(gateFor(mature, isMember = false, visit))
    }

    @Test
    fun `each question is asked on its own, as on the website`() {
        val saidMature = VisitAnswers().apply { remember(isHistorical = false) }
        assertEquals(GateQuestion.ANSWER, gateFor(historical, isMember = false, saidMature))
        val accepted = VisitAnswers().apply { remember(isHistorical = true) }
        assertNull(gateFor(historical, isMember = false, accepted))
        assertEquals(GateQuestion.ANSWER, gateFor(mature, isMember = false, accepted))
    }

    @Test
    fun `a visit's answer never opens a work for a member the database still asks`() {
        val visit = VisitAnswers().apply { remember(isHistorical = true) }
        assertEquals(GateQuestion.ANSWER, gateFor(mature, isMember = true, visit))
    }

    @Test
    fun `a required age check stays, and so does a gate this version doesn't know`() {
        val visit = VisitAnswers().apply { remember(isHistorical = true) }
        assertEquals(GateQuestion.LOG_IN, gateFor(mature.copy(matureGate = "log_in"), isMember = false, visit))
        assertEquals(GateQuestion.AGE_CHECK, gateFor(mature.copy(matureGate = "age_check"), isMember = false, visit))
        assertEquals(GateQuestion.AGE_CHECK, gateFor(mature.copy(matureGate = "something_new"), isMember = false, visit))
    }

    @Test
    fun `the marked part of a sentence is found, even when a title holds the same letters`() {
        assertEquals(MarkedText("", "Salt", " by @inkwolf."), splitMarked("<work>Salt</work> by @inkwolf.", "work"))
        assertEquals("A </work> title", splitMarked("<work>A </work> title</work> by x", "work").inside)
        assertEquals(MarkedText("No mark", "", ""), splitMarked("No mark", "work"))
    }

    @Test
    fun `the record keeps the line and the button's words without the mark`() {
        assertEquals("I accept (Terms).\nOpen it", shownAcceptance("I accept (<terms>Terms</terms>).", "Open it"))
    }

    @Test
    fun `the line about a document falls back to English`() {
        assertEquals("It argues for a state.", viewLine(historicalDocument, "ro"))
        assertEquals("", viewLine(historicalDocument.copy(views = null), "ro"))
    }
}
