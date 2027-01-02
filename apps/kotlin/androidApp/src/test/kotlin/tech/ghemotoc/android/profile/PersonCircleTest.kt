/*
 * Checks the circle with a person's initials against the website's rules (APPS-ME-1).
 * Who calls it: Gradle (:androidApp:testDebugUnitTest).
 */
package tech.ghemotoc.android.profile

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.profile.CircleColour
import tech.ghemotoc.ui.profile.circleColourFor
import tech.ghemotoc.ui.profile.initialsOf

class PersonCircleTest {
    @Test
    fun theInitialsAreTheFirstLettersOfTheFirstTwoWords() {
        assertEquals("LS", initialsOf("lia salt mine"))
        assertEquals("I", initialsOf(" inkwolf "))
        assertEquals("ȘȚ", initialsOf("ștefan țurcanu"))
        assertEquals("क्षश", initialsOf("क्षमा शर्मा"))
        assertEquals("", initialsOf(""))
    }

    @Test
    fun theStoredColourWins() {
        assertEquals(CircleColour.Sage, circleColourFor("inkwolf", "sage"))
    }

    @Test
    fun withoutOneTheSameUsernameKeepsTheSameColour() {
        // "ab" is 97 + 98 = 195, and 195 leaves 6 after sevens: the seventh colour.
        assertEquals(CircleColour.Sage, circleColourFor("ab", null))
        assertEquals(CircleColour.Sage, circleColourFor("AB", "a colour from later"))
    }
}
