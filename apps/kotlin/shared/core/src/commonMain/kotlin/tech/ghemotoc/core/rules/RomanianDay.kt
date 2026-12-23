/*
 * Today's date in Romania, as the website's romanianDay() gives it (src/lib/birthDate.ts).
 * Who calls it: the Join screen, for the age rules in BirthDate.kt: "today" is a Romanian date
 * everywhere, like the database's, so a birthday counts at the same moment on both.
 * What it calls next: nothing. Kotlin's own library has no time zones, so the one rule needed is
 * here: Romania is 2 hours ahead of UTC, and 3 from the last Sunday of March to the last Sunday of
 * October, changing at 01:00 UTC (Directive 2000/84/EC).
 */
package tech.ghemotoc.core.rules

import kotlin.time.Instant

private const val SECONDS_IN_HOUR = 3_600L
private const val SECONDS_IN_DAY = 86_400L

/** Days in the 400 years after which the calendar repeats itself. */
private const val DAYS_IN_ERA = 146_097L

/** Days from 1 March of the year 0 to 1 January 1970. */
private const val DAYS_TO_1970 = 719_468L

/**
 * The date in Romania at [now].
 *
 * @return the calendar day.
 */
fun romanianDay(now: Instant): CalendarDay {
    // Step 1: summer or winter time at this moment, in the year UTC is in.
    val seconds = now.epochSeconds
    val year = dayFrom(seconds.floorDiv(SECONDS_IN_DAY)).year
    val isSummerTime = seconds in clockChange(year, month = 3) until clockChange(year, month = 10)
    // Step 2: the date once Romania's hours are added.
    val hoursAhead = if (isSummerTime) 3 else 2
    return dayFrom((seconds + hoursAhead * SECONDS_IN_HOUR).floorDiv(SECONDS_IN_DAY))
}

/** 01:00 UTC on the last Sunday of a 31-day month, in seconds since 1970. */
private fun clockChange(year: Int, month: Int): Long {
    val lastDay = daysSince1970(year, month, day = 31)
    // 1 January 1970 was a Thursday, four days after a Sunday.
    val daysAfterSunday = (lastDay + 4).mod(7L)
    return (lastDay - daysAfterSunday) * SECONDS_IN_DAY + SECONDS_IN_HOUR
}

/** How many days a date is after 1 January 1970, counting years from March so 29 February ends one. */
private fun daysSince1970(year: Int, month: Int, day: Int): Long {
    val marchYear = if (month <= 2) year - 1L else year.toLong()
    val era = marchYear.floorDiv(400L)
    val yearOfEra = marchYear - era * 400
    val dayOfYear = (153 * ((month + 9) % 12) + 2) / 5 + day - 1
    val dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
    return era * DAYS_IN_ERA + dayOfEra - DAYS_TO_1970
}

/** The date that many days after 1 January 1970: daysSince1970() the other way round. */
private fun dayFrom(days: Long): CalendarDay {
    val shifted = days + DAYS_TO_1970
    val era = shifted.floorDiv(DAYS_IN_ERA)
    val dayOfEra = shifted - era * DAYS_IN_ERA
    val yearOfEra = (dayOfEra - dayOfEra / 1_460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
    val dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
    // Months counted from March: 0 is March, 11 is February.
    val monthFromMarch = (5 * dayOfYear + 2) / 153
    val day = dayOfYear - (153 * monthFromMarch + 2) / 5 + 1
    val month = if (monthFromMarch < 10) monthFromMarch + 3 else monthFromMarch - 9
    val year = yearOfEra + era * 400 + if (month <= 2) 1 else 0
    return CalendarDay(year.toInt(), month.toInt(), day.toInt())
}
