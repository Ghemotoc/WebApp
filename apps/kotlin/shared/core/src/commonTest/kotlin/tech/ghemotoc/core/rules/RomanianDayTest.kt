/* Today's date in Romania around midnight, the clock changes and the end of February. */
package tech.ghemotoc.core.rules

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.time.Instant

class RomanianDayTest {
    private fun dayAt(utc: String): String = isoDay(romanianDay(Instant.parse(utc)))

    @Test
    fun midnightInRomaniaIsTwoHoursEarlierThanUtcInWinter() {
        assertEquals("2026-12-23", dayAt("2026-12-23T21:59:59Z"))
        assertEquals("2026-12-24", dayAt("2026-12-23T22:00:00Z"))
        assertEquals("2027-01-01", dayAt("2026-12-31T22:00:00Z"))
    }

    @Test
    fun midnightInRomaniaIsThreeHoursEarlierThanUtcInSummer() {
        assertEquals("2027-07-01", dayAt("2027-07-01T20:59:59Z"))
        assertEquals("2027-07-02", dayAt("2027-07-01T21:00:00Z"))
    }

    @Test
    fun theClocksChangeOnTheLastSundaysOfMarchAndOctober() {
        // 28 March and 31 October 2027 are the last Sundays.
        assertEquals("2027-03-27", dayAt("2027-03-27T21:30:00Z"))
        assertEquals("2027-03-29", dayAt("2027-03-28T21:30:00Z"))
        assertEquals("2027-10-31", dayAt("2027-10-30T21:30:00Z"))
        assertEquals("2027-10-31", dayAt("2027-10-31T21:30:00Z"))
    }

    @Test
    fun aLeapYearHasItsTwentyNinthOfFebruary() {
        assertEquals("2028-02-29", dayAt("2028-02-29T12:00:00Z"))
        assertEquals("2028-03-01", dayAt("2028-02-29T22:00:00Z"))
        assertEquals("2000-02-29", dayAt("2000-02-29T12:00:00Z"))
    }
}
