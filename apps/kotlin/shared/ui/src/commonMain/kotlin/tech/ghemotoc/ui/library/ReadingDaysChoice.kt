/*
 * What a member can pick for reading days and the reading goal (S1-E16-109).
 * Who calls it: the Reading days page.
 * What it calls next: nothing. The database checks the same limits again.
 */
package tech.ghemotoc.ui.library

/** The daily targets on offer, in minutes; the website's field takes any number from 1 to 600. */
private val targetMinutes = listOf(5, 10, 15, 20, 30, 45, 60, 90, 120)

/** The most stories a month the goal can ask for. */
const val MOST_STORIES_A_MONTH: Int = 50

/** The story forms a goal can count; null is any story. */
val goalForms: List<String?> = listOf(null, "fiction", "poetry", "nonfiction_essays", "plays")

/** The reminder's time until the member picks another. */
private const val FIRST_REMINDER_TIME = "19:00"

/** The targets to pick from, with the one [saved] on the website when it is another number. */
fun targetChoices(saved: Int?): List<Int> = (targetMinutes + listOfNotNull(saved)).distinct().sorted()

/**
 * The times to pick from, every half hour, with the one [saved] when it is another.
 *
 * @param isUnder18 leaves out 22:00 to 07:00, when no reminder reaches anybody under 18 (quiet hours, Q50).
 */
fun reminderTimes(isUnder18: Boolean, saved: String?): List<String> {
    val times = (0..23).flatMap { hour ->
        val hours = hour.toString().padStart(2, '0')
        listOf("$hours:00", "$hours:30")
    }
    // Written this way, times sort like words.
    val allowed = if (isUnder18) times.filter { it >= "07:00" && it < "22:00" } else times
    return (allowed + listOfNotNull(saved)).distinct().sorted()
}

/** With another target. Without one the reminder goes off too: it couldn't know who is behind. */
fun ReadingHabitAnswer.withTarget(minutes: Int?): ReadingHabitAnswer =
    copy(target = minutes, remindersOn = remindersOn && minutes != null)

/** With the reminder on or off; the time stays for the next time it is switched on. */
fun ReadingHabitAnswer.withReminder(isOn: Boolean): ReadingHabitAnswer =
    copy(remindersOn = isOn, reminderTime = reminderTime ?: FIRST_REMINDER_TIME.takeIf { isOn })
