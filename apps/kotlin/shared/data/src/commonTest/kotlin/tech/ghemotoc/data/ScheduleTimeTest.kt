/*
 * Tests the day and time picked for a chapter on the phone's own clock (S1-E16-14). The dates and
 * zones are the ones of the website's src/lib/local-time.test.ts, so both read a time the same way.
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.datetime.TimeZone
import tech.ghemotoc.core.rules.CalendarDay
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.time.Instant

class ScheduleTimeTest {
    private val stockholm = TimeZone.of("Europe/Stockholm")
    private val newYork = TimeZone.of("America/New_York")

    private fun picked(year: Int, month: Int, day: Int, hour: Int, minute: Int = 0) =
        PickedTime(CalendarDay(year, month, day), hour, minute)

    @Test
    fun eachWriterPicksATimeOnTheirOwnClock() {
        val evening = picked(2026, 11, 22, 18)
        assertEquals(Instant.parse("2026-11-22T17:00:00Z"), momentOf(evening, stockholm))
        assertEquals(Instant.parse("2026-11-22T23:00:00Z"), momentOf(evening, newYork))
        assertEquals(evening, pickedTimeOf(Instant.parse("2026-11-22T17:00:00Z"), stockholm))
    }

    @Test
    fun aDayOrTimeThatDoesNotExistIsNoMoment() {
        assertNull(momentOf(picked(2027, 2, 30, 12), stockholm))
        assertNull(momentOf(picked(2027, 2, 28, 24), stockholm))
        assertNull(timeAfterSkippedHour(picked(2027, 2, 30, 12), stockholm))
    }

    @Test
    fun aTimeInTheSkippedHourMovesAnHourOnAndTheWriterCanBeTold() {
        // On 28 March 2027 Stockholm goes from 01:59 straight to 03:00.
        val skipped = picked(2027, 3, 28, 2, 30)
        assertEquals(Instant.parse("2027-03-28T01:30:00Z"), momentOf(skipped, stockholm))
        assertEquals(picked(2027, 3, 28, 3, 30), timeAfterSkippedHour(skipped, stockholm))
        assertNull(timeAfterSkippedHour(picked(2027, 3, 28, 3, 30), stockholm))
    }

    @Test
    fun theHourThatHappensTwiceIsTheFirstOne() {
        // On 31 October 2027 Stockholm goes from 02:59 back to 02:00.
        assertEquals(Instant.parse("2027-10-31T00:30:00Z"), momentOf(picked(2027, 10, 31, 2, 30), stockholm))
    }

    @Test
    fun aNewScheduleStartsTomorrowAtSix() {
        assertEquals(picked(2027, 1, 1, 18), firstPickedTime(Instant.parse("2026-12-31T12:00:00Z"), stockholm))
        // Already tomorrow in Stockholm, still today in New York.
        val lateEvening = Instant.parse("2026-12-23T23:30:00Z")
        assertEquals(picked(2026, 12, 25, 18), firstPickedTime(lateEvening, stockholm))
        assertEquals(picked(2026, 12, 24, 18), firstPickedTime(lateEvening, newYork))
    }

    @Test
    fun `the calendar runs from today to a year from today`() {
        val days = daysToPick(Instant.parse("2026-12-23T23:30:00Z"), TimeZone.of("Europe/Stockholm"))
        assertEquals(DaysToPick(CalendarDay(2026, 12, 24), CalendarDay(2027, 12, 24)), days)
    }
}
