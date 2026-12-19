/*
 * The full date of birth: reading the three boxes, the exact age and what sign-up says about it
 * (APPS-2d port of src/lib/birthDate.ts; DOB-1, Robert, 9 Dec 2026).
 *
 * Who calls it: the sign-up and Finish account screens in :shared:ui. The database is the
 * authority: sign_up_birth_date(), person_age() and sign_up_age_outcome_for_age() apply the same
 * rules again whatever an app sends.
 * Rules:
 * - A date of birth is a real calendar day, from 1 January 1900 up to yesterday at the latest.
 * - The age is the number of birthdays passed, on Romanian dates (the first market), like the
 *   database's age_on(); someone born on 29 February has their birthday on 1 March in other years.
 * - Under 13 is refused; while adults_only is on, under 18 is refused too.
 * "Today" comes from the caller: the screen reads it in Europe/Bucharest time, as the website's
 * romanianDay() does.
 * contracts/rule-cases/birth-date.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

/**
 * A calendar day as numbers: month 1 to 12, day 1 to 31.
 *
 * @throws IllegalArgumentException when the month or day is out of range, so an impossible day
 *   can't travel further than the place that made it (Aigner et al., 2024: model valid states).
 */
data class CalendarDay(val year: Int, val month: Int, val day: Int) {
    init {
        require(month in 1..12) { "A month runs from 1 to 12: $month" }
        require(day in 1..31) { "A day runs from 1 to 31: $day" }
    }
}

/** What sign-up says about a date of birth, before anything is sent. */
enum class BirthDateOutcome(val value: String) {
    OK("ok"),
    DATE_NEEDED("date_needed"),
    UNDER_13("under_13"),
    ADULTS_ONLY("adults_only"),
}

/** The youngest age that may join anywhere (decided 15 Oct 2026; sign_up_age_outcome_for_age()). */
const val MINIMUM_JOINING_AGE: Int = 13

/** The age from which someone is an adult, for the adults_only flag. */
const val ADULT_AGE: Int = 18

/** The earliest date of birth the database accepts (profiles_birth_date_is_plausible). */
private const val EARLIEST_BIRTH_YEAR = 1900

/** One or two digits, and four digits: ASCII only, as the website's \d. */
private val oneOrTwoDigits = Regex("^[0-9]{1,2}$")
private val fourDigits = Regex("^[0-9]{4}$")

/** Whether one day comes before another. */
private fun isBefore(first: CalendarDay, second: CalendarDay): Boolean {
    if (first.year != second.year) return first.year < second.year
    if (first.month != second.month) return first.month < second.month
    return first.day < second.day
}

/** Whether a year has 29 February (the Gregorian calendar). */
private fun isLeapYear(year: Int): Boolean = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0

/** How many days a month has. */
private fun daysInMonth(year: Int, month: Int): Int = when (month) {
    2 -> if (isLeapYear(year)) 29 else 28
    4, 6, 9, 11 -> 30
    else -> 31
}

/**
 * Reads the three boxes as a day, when they make a real calendar day before today.
 *
 * @param day the day as typed ("14").
 * @param month the month chosen ("3"), "" while none is chosen.
 * @param year the year as typed ("2012").
 * @param today today's date.
 * @return the day, or null when the boxes are empty, not a real day (31 February), before 1900
 *   or not in the past.
 */
fun readBirthDate(day: String, month: String, year: String, today: CalendarDay): CalendarDay? {
    // Step 1: digits only, with a four-digit year (the month comes from a list, so isn't trimmed).
    if (!oneOrTwoDigits.matches(day.trim()) || !oneOrTwoDigits.matches(month) ||
        !fourDigits.matches(year.trim())
    ) {
        return null
    }
    val yearNumber = year.trim().toInt()
    val monthNumber = month.toInt()
    val dayNumber = day.trim().toInt()
    // Step 2: a real calendar day (no 31 February, no month 13, no day 0), checked before a
    // CalendarDay is made, since a CalendarDay can't hold an impossible month or day.
    if (monthNumber !in 1..12 || dayNumber !in 1..daysInMonth(yearNumber, monthNumber)) return null
    // Step 3: from 1900 up to yesterday.
    val parts = CalendarDay(yearNumber, monthNumber, dayNumber)
    if (parts.year < EARLIEST_BIRTH_YEAR || !isBefore(parts, today)) return null
    return parts
}

/** The day as the database writes it ("2012-03-14"). */
fun isoDay(birthDate: CalendarDay): String {
    val month = birthDate.month.toString().padStart(2, '0')
    val day = birthDate.day.toString().padStart(2, '0')
    return "${birthDate.year}-$month-$day"
}

/**
 * The exact age on a day: the birthdays passed, as the database's age_on() counts them.
 *
 * @return the age in whole years.
 */
fun ageOnDay(birthDate: CalendarDay, today: CalendarDay): Int {
    val yearsApart = today.year - birthDate.year
    // Before this year's birthday, one year fewer. 29 February counts as 1 March in other years,
    // so a month-and-day comparison gives the same answer as the database's age().
    val birthdayStillToCome = today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)
    return if (birthdayStillToCome) yearsApart - 1 else yearsApart
}

/**
 * What sign-up says about a date of birth, before anything is sent.
 *
 * @param birthDate the day read from the boxes, or null.
 * @param isAdultsOnly the adults_only flag.
 * @param today today's date.
 * @return the outcome; only OK lets the form send.
 */
fun birthDateOutcome(birthDate: CalendarDay?, isAdultsOnly: Boolean, today: CalendarDay): BirthDateOutcome {
    if (birthDate == null) return BirthDateOutcome.DATE_NEEDED
    val age = ageOnDay(birthDate, today)
    if (age < MINIMUM_JOINING_AGE) return BirthDateOutcome.UNDER_13
    if (isAdultsOnly && age < ADULT_AGE) return BirthDateOutcome.ADULTS_ONLY
    return BirthDateOutcome.OK
}
