/* What a visitor's answers send with a database call (APPS-LIB-1). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class VisitorAnswersTest {
    private val visitor = VisitorAnswers()

    @Test
    fun aVisitorWhoAnsweredNothingSendsNothing() {
        assertEquals(emptyMap(), visitor.headers())
    }

    @Test
    fun sayingAdultSendsOnlyThat() {
        visitor.sayAdult()
        assertEquals(mapOf("X-Visitor-Adult" to "yes"), visitor.headers())
    }

    @Test
    fun theMatureAnswerAlsoSaysAdultButAcceptsNoHistoricalWording() {
        visitor.sayMature()
        assertEquals(mapOf("X-Visitor-Adult" to "yes", "X-Visitor-Mature" to "yes"), visitor.headers())
        assertFalse(visitor.acceptedHistorical)
    }

    @Test
    fun theHistoricalAnswerAlsoSaysAdultButNotMature() {
        visitor.acceptHistorical()
        assertEquals(mapOf("X-Visitor-Adult" to "yes", "X-Visitor-Historical" to "yes"), visitor.headers())
        assertFalse(visitor.saidMature)
        assertTrue(visitor.saidAdult)
    }
}
