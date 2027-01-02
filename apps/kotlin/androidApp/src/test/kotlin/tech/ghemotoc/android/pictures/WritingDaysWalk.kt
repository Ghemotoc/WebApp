/*
 * Opens Writing days from the Write tab, changes the target and keeps a streak (S1-E16-103), then
 * looks at the page of a member under 18 and at other screens.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over DaysAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f

/** A writer with one story who wrote on Monday, Wednesday and today, Thursday; the choices are kept as the database keeps them. */
private class DaysAccount(private val isAdult: Boolean = true, private val own: OwnStoryAccount = OwnStoryAccount(storyRow("Harbor lights"))) :
    DatabaseCalls,
    TableReads by own {
    /** What was saved last. */
    @Volatile var saved = choices(target = JsonPrimitive(4), hasStreak = false)

    /** True while the team has switched writing days off. */
    @Volatile var isOff = false

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> = when (name) {
        "my_writing_days" -> DataResult.Success(DataJson.decodeFromString(result, days()))
        "save_writing_habit" -> {
            saved = checkNotNull(args)
            DataResult.Success(DataJson.decodeFromString(result, "{}"))
        }
        else -> own.call(name, args, result)
    }

    private fun days(): String {
        val hasStreak = saved.getValue("wanted_shows_streak")
        val streak = if (hasStreak == JsonPrimitive(true)) """{"days":18,"is_running":true}""" else "null"
        val week = (21..27).joinToString(",") { """{"day":"2026-12-$it","wrote":${it in setOf(21, 23, 24)}}""" }
        return """{"today":"2026-12-24","is_week_shown":${!isOff},"are_milestones_shown":true,
            "days_per_week":${saved["wanted_days_per_week"]},"month_goal":${saved["wanted_month_goal"]},
            "can_show_streak":$isAdult,"shows_streak":$hasStreak,"week":[$week],"streak":$streak,"milestones":null,
            "month":{"start":"2026-12-01","last_day":"2026-12-31","words":6240,"goal":15000}}"""
    }
}

private fun choices(target: JsonPrimitive, hasStreak: Boolean) = JsonObject(
    mapOf(
        "wanted_days_per_week" to target,
        "wanted_month_goal" to JsonPrimitive(15_000),
        "wanted_shows_streak" to JsonPrimitive(hasStreak),
    ),
)

private fun open(account: DaysAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

/** Everything Writing days does, in one go. */
fun walkThroughWritingDays() {
    keepAStreak()
    underEighteen()
    switchedOff()
    val page = Shot("writing-days", route = AppRoute.WritingDays, device = Device.TallPhone)
    val keepsStreak = choices(JsonPrimitive(4), hasStreak = true)
    listOf(
        page.copy(name = "writing-days-night", device = Device.PhoneNight),
        page.copy(name = "writing-days-large", textSize = LARGEST),
        page.copy(name = "writing-days-de-large", language = "de", textSize = LARGEST),
        page.copy(name = "writing-days-sv", language = "sv"),
        page.copy(name = "writing-days-tablet", device = Device.Tablet),
    ).forEach { shot ->
        val app = open(DaysAccount().apply { saved = keepsStreak }, shot)
        app.lookFor("the month of ${shot.name}") { app.showsPart("41") }
        app.savePicture(shot.name)
        app.close()
    }
}

/** From the Write tab: the week, no target, and the streak that shows at once. */
private fun keepAStreak() {
    val account = DaysAccount()
    val app = open(account, Shot("writing-days-walk", device = Device.TallPhone))
    app.lookFor("the row") { app.shows("3 of 4") }
    app.savePicture("write-with-days")
    app.tapOn("Writing days")
    app.lookFor("the week") { app.shows("3 of 4 writing days this week") }
    app.lookFor("the month") { app.shows("Closes in 7 days") }
    assertFalse(app.showsPart("-day streak"), "Nobody has a streak before asking for one.")
    app.savePicture("writing-days")

    // "No target" is sent as null: left out, the database wouldn't know the function.
    app.tapOn("Writing days a week")
    app.tapOn("No target")
    app.lookFor("the week without a target") { app.shows("3 writing days this week") }
    app.tapOn("Keep a streak")
    app.lookFor("the streak") { app.shows("18-day streak, with two rest days a week") }
    assertEquals(choices(JsonNull, hasStreak = true), account.saved)
    app.savePicture("writing-days-streak")
    app.close()
}

/** Under 18 there is a target but no streak, and a line says so. */
private fun underEighteen() {
    val app = open(DaysAccount(isAdult = false), Shot("writing-days-under-18", route = AppRoute.WritingDays, device = Device.TallPhone))
    app.lookFor("why there is no streak") { app.shows("Under 18: days and target only, no streak.") }
    assertFalse(app.shows("Keep a streak"))
    app.savePicture("writing-days-under-18")
    app.close()
}

/** Switched off by the team, the Write tab has no way there. */
private fun switchedOff() {
    val app = open(DaysAccount().apply { isOff = true }, Shot("writing-days-off", device = Device.TallPhone))
    app.lookFor("the other rows") { app.shows("Story stats") }
    assertFalse(app.shows("Writing days"))
    app.close()
}
