/*
 * CalendarDayTest.kt: a CalendarDay can't hold an impossible month or day (APPS-2g review).
 * Comes in from: nothing; it tests BirthDate.kt directly.
 */
package tech.ghemotoc.core.rules

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull

class CalendarDayTest {
    private val today = CalendarDay(2026, 12, 18)

    @Test
    fun aMonthOutsideOneToTwelveIsRefused() {
        assertFailsWith<IllegalArgumentException> { CalendarDay(2010, 13, 1) }
    }

    @Test
    fun aDayZeroIsRefused() {
        assertFailsWith<IllegalArgumentException> { CalendarDay(2010, 1, 0) }
    }

    @Test
    fun theBoxesStillReadAnImpossibleDayAsNoDayRatherThanAnError() {
        assertNull(readBirthDate("1", "13", "2010", today))
        assertNull(readBirthDate("31", "2", "2010", today))
    }

    @Test
    fun aTwelveYearOldIsUnderTheJoiningAge() {
        val birthDate = CalendarDay(2014, 12, 19)
        assertEquals(BirthDateOutcome.UNDER_13, birthDateOutcome(birthDate, isAdultsOnly = false, today = today))
    }
}
