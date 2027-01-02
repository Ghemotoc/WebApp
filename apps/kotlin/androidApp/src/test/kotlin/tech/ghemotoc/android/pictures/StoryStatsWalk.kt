/*
 * Opens Story stats from a story and looks at its numbers (S1-E16-38), at the numbers of every story with
 * the followers over time (S1-E16-108), and takes the pictures of the
 * page for a writer with the premium numbers and for one without.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over StatsAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import android.content.Intent
import java.io.File
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.robolectric.RuntimeEnvironment
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f
private const val STORY = "Harbor lights"

/** A chapter's numbers. */
private fun chapter(number: Int, reads: Int, likes: Int, comments: Int): String =
    """{"storyTitle":"$STORY","position":$number,"title":"","reads":$reads,"likes":$likes,"comments":$comments,
        "likesPer100":${likes * 1000 / reads / 10.0},"commentsPer100":${comments * 1000 / reads / 10.0}}"""

private val chapters = listOf(chapter(1, 471, 42, 47), chapter(2, 330, 26, 39), chapter(3, 233, 25, 28))

private fun total(now: Int, change: Int?): String = """{"now":$now,"before":null,"change":$change}"""

/** The totals of the boards. */
private fun totals(followers: Int, hasChanges: Boolean): String {
    fun change(percent: Int) = percent.takeIf { hasChanges }
    return """{"reads":${total(1034, change(18))},"finished":${total(107, change(6))},"likes":${total(93, change(12))},
        "comments":${total(114, change(9))},"followers":${total(followers, change(-10))},"shares":${total(18, null)},"finishedPercent":41}"""
}

private val freeNumbers = """{"outcome":"ok","deep":false,"totals":${totals(148, hasChanges = false)},"chapters":$chapters,
    "readThrough":null,"countries":null,"editions":null,"hours":null,"sources":null,"saves":null}"""

private fun premiumNumbers(readThrough: String, moreChapters: List<String> = emptyList()): String =
    """{"outcome":"ok","deep":true,"totals":${totals(27, hasChanges = true)},"chapters":${chapters + moreChapters},"readThrough":$readThrough,
    "countries":[{"country":"RO","reads":812},{"country":"MD","reads":96},{"country":"GB","reads":58},{"country":"SE","reads":31},{"country":"other","reads":null}],
    "editions":[{"language":"en","reads":900},{"language":"ro","reads":134}],
    "hours":[{"weekday":6,"hour":20,"reads":61},{"weekday":1,"hour":8,"reads":null}],
    "sources":[{"source":"discover","reads":690},{"source":"search","reads":141},{"source":"tags","reads":24},
      {"source":"shared_link","reads":119},{"source":"profile","reads":52},{"source":"other","reads":8}],
    "saves":{"bookshelves":46,"savedForLater":31,"library":72,"shares":18,"quoteCards":7}}"""

/** The share of [count] chapters' readers; the last one has too few to tell. */
private fun readThrough(count: Int): String {
    val shares = (1..count).map { if (count > 3 && it == count) null else listOf(100, 78, 59).getOrElse(it - 1) { _ -> 59 - 3 * it } }
    return """{"starters":471,"chapters":[${shares.withIndex().joinToString(",") { (index, share) ->
        """{"position":${index + 1},"reached":${share?.times(4)},"percent":$share}"""
    }}]}"""
}

/** The followers at the end of each of thirteen weeks; the first two have too few to tell. */
private val followerWeeks: String = (0..12).joinToString(",", """{"points":[""", "]}") { week ->
    val day = java.time.LocalDate.of(2026, 10, 5).plusWeeks(week.toLong())
    """{"starts_on":"$day","total":${if (week < 2) null else 100 + week * week},"gained":${if (week < 2) null else week * 2 - 1}}"""
}

/** The writer of one story, with [numbers] for whatever is asked. */
private class StatsAccount(@Volatile var numbers: String, private val own: OwnStoryAccount = OwnStoryAccount(storyRow(STORY))) :
    DatabaseCalls,
    TableReads by own {
    /** True while the phone is offline. */
    @Volatile var isOffline = false

    /** What the page asked for last. */
    @Volatile var asked: JsonObject? = null

    /** How many days of followers it asked for last. */
    @Volatile var askedDays: JsonElement? = null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (name == "writer_followers_line") {
            askedDays = args?.get("range_days")
            return if (isOffline) DataResult.Failure(DataProblem.Offline) else DataResult.Success(DataJson.decodeFromString(result, followerWeeks))
        }
        if (name != "story_stats") return own.call(name, args, result)
        asked = args
        if (isOffline) return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(result, numbers))
    }
}

private fun open(account: StatsAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

/** Everything Story stats shows, in one go. */
fun walkThroughStoryStats() {
    openStatsFromTheStory()
    comeBackOnline()
    lookAtTheFollowers()
    pictureTheNumbers()
    saveTheFile()
}

/** The last row writes the numbers on the page to a file and asks where to keep it. */
private fun saveTheFile() {
    val app = open(StatsAccount(freeNumbers), Shot("story-stats-file", route = AppRoute.StoryStats("harbor"), device = Device.TallPhone))
    app.lookFor("the last row") { app.shows("Download CSV") }
    app.tapOn("Download CSV")
    var saving: Intent? = null
    app.waitFor("the window to save") {
        saving = saving ?: app.startedActivity()
        saving != null
    }
    assertEquals("text/csv", saving?.type)
    val name = checkNotNull(saving?.getStringExtra(Intent.EXTRA_TITLE))
    assertTrue(Regex("$STORY stats \\d{4}-\\d\\d-\\d\\d to \\d{4}-\\d\\d-\\d\\d\\.csv").matches(name), name)
    val file = File(RuntimeEnvironment.getApplication().cacheDir, "books/$name").readText()
    assertTrue("Section,Item,Value" in file.lines().first(), file)
    app.close()
}

/** The row on a story's page opens the numbers of that story. */
private fun openStatsFromTheStory() {
    val account = StatsAccount(premiumNumbers(readThrough(3)))
    val app = open(account, Shot("story-stats-from-story"))
    app.tapOn(STORY)
    app.tapOn("Story stats")
    app.lookFor("the numbers") { app.shows("Totals") }
    assertEquals(JsonPrimitive("harbor"), account.asked?.get("story_slug"))
    app.close()
}

/** Without a connection the page says so and keeps the choices; Try again brings the numbers. */
private fun comeBackOnline() {
    val account = StatsAccount(freeNumbers).apply { isOffline = true }
    val app = open(account, Shot("story-stats-offline", route = AppRoute.StoryStats()))
    app.lookFor("why there are no numbers") { app.shows("Try again") }
    app.savePicture("story-stats-offline")
    assertEquals(JsonNull, account.asked?.get("story_slug"), "Every story is asked for.")
    account.isOffline = false
    app.tapOn("Try again")
    app.lookFor("the numbers") { app.shows("Totals") }
    assertFalse(app.showsPart("Read-through"), "A writer without the premium numbers sees none of them.")
    app.close()
}

/** Every story together: the line of followers, the same numbers as rows, and another time. */
private fun lookAtTheFollowers() {
    val account = StatsAccount(premiumNumbers("null"))
    val app = open(account, Shot("story-stats-followers", route = AppRoute.StoryStats(), device = Device.TallPhone))
    app.lookFor("the followers now") { app.shows("244 followers") }
    assertEquals(JsonPrimitive(90), account.askedDays, "Ninety days at first, as on the website.")
    assertTrue(app.showsPart("42 likes, 47 comments"), "Every writer sees the numbers of each chapter.")
    app.savePicture("story-stats-followers")
    app.tapOn("Show as")
    app.tapOn("Table")
    app.lookFor("a week in the table") { app.showsPart("244 followers") && app.showsPart("+23") }
    assertTrue(app.showsPart("fewer than 5 followers"), "A small number is never told.")
    app.savePicture("story-stats-followers-table")
    app.tapOn("Time range")
    app.tapOn("12 months")
    app.lookFor("the longer time") { account.askedDays == JsonPrimitive(365) }
    app.close()

    // The followers belong to the writer, so the numbers of one story have none.
    val one = open(StatsAccount(premiumNumbers(readThrough(3))), Shot("story-stats-one", route = AppRoute.StoryStats("harbor"), device = Device.TallPhone))
    one.lookFor("the numbers") { one.shows("Totals") }
    assertFalse(one.showsPart("Followers over time"))
    one.close()
}

private fun picture(shot: Shot, numbers: String) {
    val app = open(StatsAccount(numbers), shot)
    app.lookFor("the numbers of ${shot.name}") { app.showsPart(if (shot.language == "ro") "Total" else "Totals") }
    app.savePicture(shot.name)
    app.close()
}

/** The boards D22 and D23, tablets, night and the largest text. */
private fun pictureTheNumbers() {
    val one = Shot("story-stats", route = AppRoute.StoryStats("harbor"))
    val premium = premiumNumbers(readThrough(3))
    picture(one.copy(device = Device.TallPhone), premium)
    picture(one.copy(name = "story-stats-night", device = Device.PhoneNight), premium)
    picture(one.copy(name = "story-stats-free"), freeNumbers)
    picture(one.copy(name = "story-stats-free-every", route = AppRoute.StoryStats()), freeNumbers)
    picture(one.copy(name = "story-stats-large", device = Device.TallPhone, textSize = LARGEST), premium)
    picture(one.copy(name = "story-stats-ro-large", device = Device.TallPhone, language = "ro", textSize = LARGEST), premium)
    picture(one.copy(name = "story-stats-tablet", device = Device.UprightTablet), premium)
    picture(one.copy(name = "tablet-story-stats", device = Device.TabletNight), premium)
    val longBook = premiumNumbers(readThrough(15), (4..15).map { chapter(it, 100 + it, 9, 11) })
    picture(one.copy(name = "story-stats-long-book", device = Device.TallPhone), longBook)
    picture(one.copy(name = "story-stats-every-large", route = AppRoute.StoryStats(), device = Device.TallPhone, textSize = LARGEST), freeNumbers)
    picture(one.copy(name = "story-stats-every-night", route = AppRoute.StoryStats(), device = Device.PhoneNight), freeNumbers)
    picture(one.copy(name = "story-stats-every", route = AppRoute.StoryStats(), device = Device.TallPhone), premiumNumbers("null"))
}
