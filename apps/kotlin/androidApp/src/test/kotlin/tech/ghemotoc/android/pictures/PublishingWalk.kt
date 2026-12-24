/*
 * Puts a chapter out, schedules it and changes the list of chapters the way a finger does (S1-E16-14).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over PublishingAccount.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val TIMES = """"last_published_at":"2026-12-11T17:00:00Z","scheduled_for":"2027-01-08T17:00:00Z""""

/** The functions that answer with an outcome, and what the chapter's status is after each. */
private val statusAfter = mapOf(
    "publish_chapter" to "published",
    "schedule_chapter" to "scheduled",
    "cancel_schedule" to "draft",
    "update_published_chapter" to "published",
    "unpublish_chapter" to "unpublished",
)

/** An account whose one chapter goes out and comes back, and which remembers what it was asked. */
private class PublishingAccount(
    @Volatile var status: String = "draft",
    val followers: Int = 148,
    val lastMark: String = """{"number":4,"is_last":false,"can_mark":true}""",
) : DatabaseCalls, TableReads {
    /** What the next publishing step answers. */
    @Volatile var outcome = "ok"

    @Volatile var lastCall: Pair<String, JsonObject?> = "" to null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val answer = when (name) {
            "my_chapter_last_state" -> lastMark
            "chapter_followers_to_tell" -> followers.toString()
            "set_chapter_last" -> """{"outcome":"ok"}"""
            in statusAfter -> {
                lastCall = name to args
                if (outcome == "ok") status = statusAfter.getValue(name)
                """{"outcome":"$outcome"}"""
            }
            else -> return DataResult.Failure(DataProblem.ServerError)
        }
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(emptyList())

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> {
        val chapter = """[{"code":"$value","status":"$status","position":4,"draft_title":"The night porter","draft_version":1,
            "draft_body":"The lift stopped between six and seven.","draft_saved_at":"${java.time.Instant.now()}",$TIMES,
            "stories":{"slug":"lift","title":"Under the Lift","visibility":"public",
            "chapters":[{"position":1},{"position":2},{"position":3},{"position":4}]}}]"""
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), chapter))
    }

    /** What the last step sent as [name]. */
    fun sent(name: String): JsonPrimitive? = lastCall.second?.get(name) as? JsonPrimitive
}

/** The whole walk; each step fails with its own words. A tap takes the window's button before the bar's. */
fun walkThroughPublishing() {
    val account = PublishingAccount()
    val app = openEditor(Shot("publish-now"), account)

    // Step 1: a refusal stays in the window and says why.
    app.tapOn("Publish")
    app.waitFor("the window") { app.shows("Publish chapter 4") }
    app.savePicture("publish-now")
    account.outcome = "empty"
    app.tapOn("Publish")
    app.waitFor("the reason") { app.shows("Write something before you publish.") }
    app.savePicture("publish-refused")

    // Step 2: without the notification, and out it goes.
    account.outcome = "ok"
    app.tapOn("Tell 148 followers")
    app.tapOn("Publish")
    app.waitFor("Update in the bar") { app.shows("Update") }
    assertEquals("publish_chapter", account.lastCall.first)
    assertEquals("false", account.sent("tell_followers")?.content)
    app.savePicture("editor-published")

    // Step 3: a chapter that is out can be taken back.
    app.tapOn("Update")
    app.waitFor("the published window") { app.shows("Unpublish chapter") }
    app.savePicture("publish-published")
    app.tapOn("Unpublish chapter")
    app.waitFor("Publish in the bar") { app.shows("Publish") && !app.shows("Update") }
    assertEquals("unpublished", account.status)

    // Step 4: later, with the day and the time from the phone's own pickers.
    app.tapOn("Publish")
    app.waitFor("the window again") { app.shows("Later") }
    app.tapOn("Later")
    app.tapOn("Last chapter")
    app.savePicture("publish-later")
    app.tapOn("Day")
    app.savePicture("publish-day")
    app.tapOn("OK")
    app.tapOn("Time")
    app.savePicture("publish-time")
    app.tapOn("OK")
    app.tapOn("Schedule")
    app.waitFor("Schedule in the bar") { account.status == "scheduled" && app.showsPart("Scheduled for") }
    assertEquals("true", account.sent("as_last")?.content)
    app.tapOn("Schedule")
    app.waitFor("Cancel schedule") { app.shows("Cancel schedule") }
    app.savePicture("publish-scheduled")
    app.tapOn("Cancel schedule")
    app.waitFor("a draft again") { account.status == "draft" && !app.showsPart("Scheduled for") }
    assertFalse(app.shows("Cancel schedule"))
    app.close()
}

/** The window on other screens, and with a mark that an earlier chapter has. */
fun publishOnOtherScreens() {
    val earlierMark = """{"number":4,"is_last":false,"can_mark":true,"marked_number":3}"""
    val shots = listOf(
        Shot("publish-later-large", textSize = 2f),
        Shot("publish-later-small", device = Device.SmallPhone),
        Shot("publish-later-tablet", device = Device.Tablet),
        Shot("publish-later-night", device = Device.PhoneNight),
        Shot("publish-later-ro", language = "ro"),
    )
    shots.forEach { shot ->
        val isRomanian = shot.language == "ro"
        val app = openEditor(shot, PublishingAccount(lastMark = earlierMark))
        val later = if (isRomanian) "Mai târziu" else "Later"
        app.tapOn(if (isRomanian) "Publică" else "Publish")
        app.waitFor("the window") { app.shows(later) }
        app.tapOn(later)
        app.savePicture(shot.name)
        app.close()
    }
}

/** Opens chapter 4 in the editor, with its standing read. */
private fun openEditor(shot: Shot, account: PublishingAccount): OpenApp {
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
    val app = openApp(shot.copy(tab = TopLevelDestination.Write, route = AppRoute.ChapterEditor("c4")), backend)
    val button = if (shot.language == "ro") "Publică" else "Publish"
    app.waitFor("the chapter") { app.shows(button) }
    return app
}
