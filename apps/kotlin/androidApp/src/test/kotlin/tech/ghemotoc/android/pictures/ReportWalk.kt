/*
 * Opens Report on everything that members make, the way a finger does (S1-E16-87; CLAUDE.md rule 6:
 * every kind of content has a report button). Google's store page promises it too.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the recorded answers; the fingers of ScreenCamera.kt.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val SOMEBODYS_SHELF = "00000000-0000-4000-9200-000000000001"

/** The member's own shelf of the recorded answers, as somebody else's public one. */
private val shelfOfSomebodyElse = mapOf(
    "reading_list {\"list_id\":\"$SOMEBODYS_SHELF\"}" to
        """{"id":"$SOMEBODYS_SHELF","name":"For a rainy Sunday","owner":{"handle":"adult_writer","pen_name":"Lia Scrie"},
            "covers":[],"is_own":false,"entries":[],"is_public":true,"story_count":4}""",
)

/**
 * One thing to report.
 *
 * @property person whose recorded answers are read.
 * @property route the page it stands on.
 * @property window the title of the report window, which names what is reported.
 * @property taps what is pressed on the way, Report last.
 * @property held the words of a message to keep a finger on first.
 * @property instead answers that win over the recorded ones.
 */
private class Reportable(
    val person: String,
    val route: AppRoute,
    val window: String,
    val taps: List<String>,
    val held: String? = null,
    val instead: Map<String, String> = emptyMap(),
)

private val everythingToReport = listOf(
    Reportable("teacher", AppRoute.Story("sample-1"), "Report this story", listOf("More options", "Report story")),
    Reportable("teacher", AppRoute.Chapter("sample-1", "smp00101"), "Report this chapter", listOf("More options", "Report")),
    Reportable("teacher", AppRoute.Writer("adult_writer"), "Report this profile", listOf("More options", "Report")),
    Reportable("teacher", AppRoute.Shelf(SOMEBODYS_SHELF), "Report this list", listOf("Report"), instead = shelfOfSomebodyElse),
    Reportable("reader-pages", AppRoute.ChapterComments("ends", "rdr1"), "Report this comment", listOf("More for the comment by Mara", "Report")),
    Reportable("reader-pages", AppRoute.Chapter("recipe", "rdr1"), "Report this picture", listOf("Report")),
    Reportable("story-pages", AppRoute.Series("under-slanic"), "Report this series", listOf("More options", "Report this series")),
    Reportable("forums", AppRoute.Thread(12, post = 1), "Report this thread", listOf("More options", "Report thread")),
    Reportable("forums", AppRoute.Thread(12, post = 1), "Report this post", listOf("More for post 2", "Report post")),
    Reportable("forums", AppRoute.Space("fantasy"), "Report this space", listOf("More options", "Report space")),
    Reportable("atlas-pages", AppRoute.StoryWorld("sample-1", "c1"), "Report this from the story’s world", listOf("Report “Mira Dalca”")),
    Reportable("inbox", AppRoute.Chat("inkwolf"), "Report this profile", listOf("More options", "Report")),
    Reportable("inbox", AppRoute.Chat("inkwolf"), "Report this message", listOf("Report"), held = "choir chapter"),
)

/** Every kind opens its own report window, with its reasons. */
fun reportEverything() = everythingToReport.forEach { item ->
    val database = SampleDatabase(item.person, live = null, item.instead)
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, files = SamplePhotos, tables = database)
    val app = openApp(Shot("report", TopLevelDestination.Home, item.route), backend)
    app.measureParts()
    item.held?.let { app.pressLongOn(it) }
    item.taps.forEach { app.tapOn(it) }
    app.lookFor(item.window) { app.shows(item.window) }
    app.lookFor("the button that sends it") { app.controls.any { it.saysAnywhere("Send report") } }
    app.close()
}
