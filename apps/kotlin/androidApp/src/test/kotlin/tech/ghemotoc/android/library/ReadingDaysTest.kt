/* The reading-days chart's rules, and which list a route opens (APPS-LIB-1). */
package tech.ghemotoc.android.library

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.library.OwnList
import tech.ghemotoc.ui.library.ReadingDayAnswer
import tech.ghemotoc.ui.library.ReadingHabitAnswer
import tech.ghemotoc.ui.library.chartTop
import tech.ghemotoc.ui.library.shareOfChart
import tech.ghemotoc.ui.library.weekdayOf
import java.time.LocalDate

class ReadingDaysTest {
    @Test
    fun `every date falls on its weekday, leap years included`() {
        var day = LocalDate.of(2027, 12, 25)
        repeat(500) {
            // Java counts Monday as 1.
            assertEquals(day.dayOfWeek.value - 1, weekdayOf(day.toString()), day.toString())
            day = day.plusDays(1)
        }
    }

    @Test
    fun `a text that isn't a date has no weekday`() {
        listOf("", "today", "2026-13-01", "2026-12").forEach { assertNull(weekdayOf(it), it) }
    }

    @Test
    fun `the chart is as tall as the best day or the target`() {
        val days = listOf(ReadingDayAnswer("2026-12-22", 45), ReadingDayAnswer("2026-12-23", 0))
        assertEquals(45, chartTop(ReadingHabitAnswer(target = 20, lastSevenDays = days)))
        assertEquals(60, chartTop(ReadingHabitAnswer(target = 60, lastSevenDays = days)))
        assertEquals(0f, shareOfChart(0, chartTop(ReadingHabitAnswer())))
    }

    @Test
    fun `an unknown list name opens Reading`() {
        assertEquals(OwnList.Saved, OwnList.fromKey("saved"))
        assertEquals(OwnList.Reading, OwnList.fromKey("something-older"))
    }
}
