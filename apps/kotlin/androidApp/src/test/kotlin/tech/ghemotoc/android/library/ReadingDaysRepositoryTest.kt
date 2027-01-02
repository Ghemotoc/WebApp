/* What is sent for reading days and the reading goal, and what a member can pick (S1-E16-109). */
package tech.ghemotoc.android.library

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.library.LibraryContent
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.library.ReadingDaysRepository
import tech.ghemotoc.ui.library.ReadingGoalAnswer
import tech.ghemotoc.ui.library.ReadingGoalChoice
import tech.ghemotoc.ui.library.ReadingHabitAnswer
import tech.ghemotoc.ui.library.reminderTimes
import tech.ghemotoc.ui.library.targetChoices
import tech.ghemotoc.ui.library.withReminder
import tech.ghemotoc.ui.library.withTarget

class ReadingDaysRepositoryTest {
    private val database = FakeLibraryDatabase().apply {
        listOf("start_reading_habit", "stop_reading_habit", "save_reading_habit", "save_reading_goal").forEach { answers[it] = "{}" }
    }
    private val repository = ReadingDaysRepository(database) { "Europe/Stockholm" }

    private fun sent(name: String) = checkNotNull(database.calls.last { it.name == name }.args)

    @Test
    fun `no target and no time are sent as null, not left out`() = runBlocking {
        assertIs<DataResult.Success<Unit>>(repository.save(ReadingHabitAnswer()))
        val sent = sent("save_reading_habit")
        assertEquals(JsonNull, sent["wanted_target"])
        assertEquals(JsonNull, sent["wanted_reminder_time"])
        assertEquals(JsonPrimitive(false), sent["wanted_reminders_on"])
        assertEquals(JsonPrimitive("Europe/Stockholm"), sent["device_time_zone"])
    }

    @Test
    fun `removing the goal sends null for both, and any story is a null form`() = runBlocking {
        repository.saveGoal(null)
        assertEquals(setOf(JsonNull), sent("save_reading_goal").values.toSet())
        repository.saveGoal(ReadingGoalChoice(storiesPerMonth = 3))
        assertEquals(JsonPrimitive(3), sent("save_reading_goal")["wanted_stories_per_month"])
        assertEquals(JsonNull, sent("save_reading_goal")["wanted_category_slug"])
    }

    @Test
    fun `turning on sends the phone's clock`() = runBlocking {
        repository.start()
        assertEquals(JsonPrimitive("Europe/Stockholm"), sent("start_reading_habit")["device_time_zone"])
    }

    @Test
    fun `without a target the reminder goes off and keeps its time`() {
        val habit = ReadingHabitAnswer(target = 20).withReminder(isOn = true)
        assertEquals("19:00", habit.reminderTime)
        assertFalse(habit.withTarget(null).remindersOn)
        assertEquals("19:00", habit.withTarget(null).reminderTime)
        assertTrue(habit.withTarget(30).remindersOn)
        assertNull(ReadingHabitAnswer(target = 20).withReminder(isOn = false).reminderTime)
    }

    @Test
    fun `nobody under 18 can pick a time in the quiet hours`() {
        val times = reminderTimes(isUnder18 = true, saved = null)
        assertEquals("07:00", times.first())
        assertEquals("21:30", times.last())
        assertEquals(48, reminderTimes(isUnder18 = false, saved = "19:00").size)
        assertTrue("19:15" in reminderTimes(isUnder18 = true, saved = "19:15"), "a time set on the website stays")
    }

    @Test
    fun `a target set on the website stays among the choices`() {
        assertTrue(25 in targetChoices(25))
        assertEquals(targetChoices(null), targetChoices(20))
    }

    @Test
    fun `the goal is reached at most once`() {
        assertEquals(0.6f, ReadingGoalAnswer(goal = ReadingGoalChoice(5), finishedThisMonth = 3).part)
        assertEquals(1f, ReadingGoalAnswer(goal = ReadingGoalChoice(5), finishedThisMonth = 9).part)
        assertEquals(0f, ReadingGoalAnswer(finishedThisMonth = 9).part)
    }

    @Test
    fun `a goal that can't be read hides only the goal`() = runBlocking {
        database.failures["my_reading_goal"] = offline
        val library = assertIs<DataResult.Success<LibraryContent>>(LibraryRepository(database).library()).value
        assertFalse(assertIs<LibraryContent.Member>(library).readingGoal.isShown)
    }
}
