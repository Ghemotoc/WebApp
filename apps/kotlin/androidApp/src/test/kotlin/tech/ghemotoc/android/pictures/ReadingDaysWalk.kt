/*
 * Turns reading days on from the Library, sets a target, a reminder and a goal, and turns them off
 * again (S1-E16-109); then the page under 18 and on other screens.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over HabitAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

/** A reader whose choices are kept as the database keeps them. */
private class HabitAccount(private val isUnder18: Boolean = false, private val own: SampleDatabase = SampleDatabase("teacher", live = null)) :
    DatabaseCalls,
    TableReads by own {
    /** What was saved last for reading days; null while they are off. */
    @Volatile var habit: JsonObject? = null

    /** What was saved last for the goal. */
    @Volatile var goal: JsonObject? = null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> = when (name) {
        "my_reading_habit" -> answer(result, habitJson())
        "my_reading_goal" -> answer(result, goalJson())
        "start_reading_habit" -> saved(result) { habit = habitChoice(target = null, time = null) }
        "stop_reading_habit" -> saved(result) { habit = null }
        "save_reading_habit" -> saved(result) { habit = args }
        "save_reading_goal" -> saved(result) { goal = args }
        else -> own.call(name, args, result)
    }

    private fun <R> answer(result: KSerializer<R>, json: String): DataResult<R> =
        DataResult.Success(DataJson.decodeFromString(result, json))

    private fun <R> saved(result: KSerializer<R>, change: () -> Unit): DataResult<R> {
        change()
        return answer(result, "{}")
    }

    private fun habitJson(): String {
        val now = habit ?: return "null"
        val minutes = listOf(12, 0, 25, 31, 8, 0, 18)
        val days = minutes.mapIndexed { place, count -> """{"day":"2026-12-${17 + place}","minutes":$count}""" }
        return """{"target":${now["wanted_target"]},"remindersOn":${now["wanted_reminders_on"]},
            "reminderTime":${now["wanted_reminder_time"]},"daysThisWeek":3,"minutesToday":18,
            "lastSevenDays":[${days.joinToString()}],"isUnder18":$isUnder18}"""
    }

    private fun goalJson(): String {
        val count = goal?.get("wanted_stories_per_month")?.takeIf { it != JsonNull }
        val choice = if (count == null) "null" else """{"stories_per_month":$count,"category_slug":${goal?.get("wanted_category_slug")}}"""
        return """{"is_shown":true,"month_start":"2026-12-01","goal":$choice,"finished_this_month":3}"""
    }
}

private fun habitChoice(target: Int?, time: String?) = JsonObject(
    mapOf(
        "wanted_target" to JsonPrimitive(target),
        "wanted_reminders_on" to JsonPrimitive(time != null),
        "wanted_reminder_time" to JsonPrimitive(time),
    ),
)

private fun goalChoice(count: Int, form: String?) =
    JsonObject(mapOf("wanted_stories_per_month" to JsonPrimitive(count), "wanted_category_slug" to JsonPrimitive(form)))

private fun open(account: HabitAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Library), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

/** Everything reading days and the goal do, in one go. */
fun walkThroughReadingDays() {
    setThemUpFromTheLibrary()
    underEighteenHasNoNightTimes()
    chartAtNight()
    val page = Shot("reading-days", route = AppRoute.ReadingDays, device = Device.TallPhone)
    listOf(
        page.copy(name = "reading-days-night", device = Device.PhoneNight),
        page.copy(name = "reading-days-large", textSize = LARGEST),
        page.copy(name = "reading-days-de-large", language = "de", textSize = LARGEST),
        page.copy(name = "reading-days-sv", language = "sv"),
        page.copy(name = "reading-days-tablet", device = Device.Tablet),
    ).forEach { shot ->
        val account = HabitAccount().apply {
            habit = habitChoice(target = 20, time = "19:00")
            goal = goalChoice(count = 5, form = "poetry")
        }
        val app = open(account, shot)
        app.lookFor("the time of ${shot.name}") { app.showsPart("19:00") }
        app.savePicture(shot.name)
        app.close()
    }
}

/** From the invitation in History to a target, a reminder and a goal, and off again. */
private fun setThemUpFromTheLibrary() {
    val account = HabitAccount()
    val app = open(account, Shot("reading-days-walk", device = Device.TallPhone))
    app.lookFor("the tabs") { app.shows("History") }
    app.tapOn("History")
    app.lookFor("the invitation") { app.shows("Turn it on") && app.shows("No reading goal yet") }
    app.savePicture("library-history-invite")
    app.tapOn("Turn it on")
    app.lookFor("the page") { app.shows("Set a goal") && app.showsPart("Count reading days") }
    app.savePicture("reading-days-off")

    app.tapOn("Turn it on")
    app.lookFor("the target") { app.showsPart("Daily target, in minutes") }
    app.tapOn("Daily target, in minutes")
    app.tapOn("20 min")
    app.tapOn("Remind me if I haven’t reached it")
    app.lookFor("the time") { app.shows("19:00") }
    assertEquals(JsonPrimitive(20), account.habit?.get("wanted_target"))
    assertEquals("19:00", account.habit?.get("wanted_reminder_time")?.jsonPrimitive?.content)

    app.tapOn("Set a goal")
    app.lookFor("the goal") { app.showsPart("Stories a month") }
    app.tapOn("What to read")
    app.tapOn("Poetry")
    app.lookFor("the saved goal") { account.goal == goalChoice(count = 5, form = "poetry") }
    app.savePicture("reading-days")

    // Back in the Library, both show at once.
    app.pressBack()
    app.lookFor("the goal in History") { app.showsPart("3 of 5 stories this month") }
    app.lookFor("the days in History") { app.showsPart("18 of 20 minutes today") }
    app.savePicture("library-history-goal")
    app.tapOn("Change target")
    turnOff(app, account)
    app.close()
}

/** Turning off asks first; "Keep it" changes nothing. */
private fun turnOff(app: OpenApp, account: HabitAccount) {
    app.lookFor("the way to stop") { app.shows("Turn off and delete the minutes") }
    app.tapOn("Turn off and delete the minutes")
    app.lookFor("the question") { app.shows("Keep it") }
    app.savePicture("reading-days-turn-off")
    app.tapOn("Keep it")
    assertEquals(JsonPrimitive(20), account.habit?.get("wanted_target"))
    app.tapOn("Turn off and delete the minutes")
    app.tapOn("Yes, turn it off")
    app.lookFor("reading days off") { account.habit == null && app.shows("Turn it on") }
}

/** Under 18 no time between 22:00 and 07:00 is on offer. */
private fun underEighteenHasNoNightTimes() {
    val account = HabitAccount(isUnder18 = true).apply { habit = habitChoice(target = 20, time = "19:00") }
    val app = open(account, Shot("reading-days-under-18", route = AppRoute.ReadingDays, device = Device.TallPhone))
    app.lookFor("the time") { app.shows("19:00") }
    app.tapOn("Time")
    app.lookFor("the times") { app.shows("07:00") }
    assertFalse(app.shows("06:30"), "No reminder reaches anybody under 18 before 07:00.")
    app.close()
}

/** The other days' bars must show against the box at night too. */
private fun chartAtNight() {
    val account = HabitAccount().apply { habit = habitChoice(target = 20, time = null) }
    val app = open(account, Shot("library-history-night", device = Device.PhoneNight))
    app.lookFor("the tabs") { app.shows("History") }
    app.tapOn("History")
    app.lookFor("the chart") { app.showsPart("18 of 20 minutes today") }
    app.savePicture("library-history-night")
    app.close()
}
