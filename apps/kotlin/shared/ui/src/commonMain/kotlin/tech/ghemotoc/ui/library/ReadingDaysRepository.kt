/*
 * The member's reading days and reading goal (S1-E16-109; the website's
 * src/features/reading-habit/api/readingHabit.ts and src/features/library/api/readingGoal.ts).
 * Who calls it: the Library and the Reading days page.
 * What it calls next: my_reading_habit(), my_reading_goal() and the four functions that change them.
 * The database holds every rule, also the quiet hours under 18; nobody but the member reads any of it.
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.datetime.TimeZone
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.MyReadingGoalRpc
import tech.ghemotoc.core.database.MyReadingHabitRpc
import tech.ghemotoc.core.database.SaveReadingGoalRpc
import tech.ghemotoc.core.database.SaveReadingHabitRpc
import tech.ghemotoc.core.database.StartReadingHabitRpc
import tech.ghemotoc.core.database.StopReadingHabitRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.map

/** What the Reading days page shows. @property habit null while reading days are off. */
data class ReadingDaysChoices(val habit: ReadingHabitAnswer?, val goal: ReadingGoalAnswer)

/**
 * Reads and changes them.
 *
 * @param deviceZone the clock the phone follows, so "today" and the reminder are the reader's own.
 */
class ReadingDaysRepository(
    private val calls: DatabaseCalls,
    private val deviceZone: () -> String = { TimeZone.currentSystemDefault().id },
) {
    /** Reading days with the last seven days, or null while they are off. */
    suspend fun habit(): DataResult<ReadingHabitAnswer?> =
        calls.call(MyReadingHabitRpc.NAME, null, ReadingHabitAnswer.serializer().nullable)

    /** The goal and how far it is. */
    suspend fun goal(): DataResult<ReadingGoalAnswer> =
        calls.call(MyReadingGoalRpc.NAME, null, ReadingGoalAnswer.serializer())

    /** Both, for the page that changes them. */
    suspend fun now(): DataResult<ReadingDaysChoices> = coroutineScope {
        val goal = async { goal() }
        habit().then { days -> goal.await().map { ReadingDaysChoices(days, it) } }
    }

    /** Turns reading days on, with no target and no reminder yet. */
    suspend fun start(): DataResult<Unit> =
        change(StartReadingHabitRpc.NAME, "device_time_zone" to JsonPrimitive(deviceZone()))

    /** Turns reading days off and deletes the minutes. */
    suspend fun stop(): DataResult<Unit> = change(StopReadingHabitRpc.NAME)

    /** Keeps the target and the reminder of [habit]. */
    suspend fun save(habit: ReadingHabitAnswer): DataResult<Unit> = change(
        SaveReadingHabitRpc.NAME,
        "wanted_target" to JsonPrimitive(habit.target),
        "wanted_reminders_on" to JsonPrimitive(habit.remindersOn),
        "wanted_reminder_time" to JsonPrimitive(habit.reminderTime),
        "device_time_zone" to JsonPrimitive(deviceZone()),
    )

    /** Keeps [goal]; null removes it. */
    suspend fun saveGoal(goal: ReadingGoalChoice?): DataResult<Unit> = change(
        SaveReadingGoalRpc.NAME,
        "wanted_stories_per_month" to JsonPrimitive(goal?.storiesPerMonth),
        "wanted_category_slug" to JsonPrimitive(goal?.categorySlug),
    )

    /**
     * The generated Args leave a null out, but here null means "no target", "no time" or "no goal"
     * and the functions have no default for it, so every argument is sent: JsonPrimitive(null) is null.
     */
    private suspend fun change(name: String, vararg args: Pair<String, JsonPrimitive>): DataResult<Unit> =
        calls.call(name, if (args.isEmpty()) null else JsonObject(args.toMap()), Unit.serializer())
}
