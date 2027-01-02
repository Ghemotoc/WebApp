/*
 * Takes the pictures of Comments on the chapters (S1-E16-102): a phone and a tablet, by day, at
 * night and with the largest text.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over ReaderCommentsAccount.
 */
package tech.ghemotoc.android.pictures

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST_TEXT = 2f

/** Two comments on two stories, one of them cut short, and older ones left. */
private const val TWO_COMMENTS = """{"stories":[{"slug":"harbor","title":"Harbor lights"},{"slug":"tides","title":"Tides"}],
    "has_more":true,"comments":[
    {"id":"c2","display_name":"Mara Lin","handle":"maralin","story_slug":"harbor","story_title":"Harbor lights",
    "chapter_code":"ch3","chapter_position":3,"body":"The ending caught me off guard. I read it twice.",
    "is_shortened":false,"created_at":"2026-12-01T10:00:00+00:00"},
    {"id":"c1","display_name":"Tudor","handle":"tudor","story_slug":"tides","story_title":"Tides",
    "chapter_code":"ch1","chapter_position":1,"body":"I love how the sea is a character here and",
    "is_shortened":true,"created_at":"2026-11-28T08:30:00+00:00"}]}"""

/** The writer whose chapters were commented on. */
private class ReaderCommentsAccount(private val own: OwnStoryAccount = OwnStoryAccount(storyRow("Harbor lights"))) :
    DatabaseCalls,
    TableReads by own {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        if (name != "my_chapter_comments") return own.call(name, args, result)
        return DataResult.Success(DataJson.decodeFromString(result, TWO_COMMENTS))
    }
}

/** Opens the page for [shot] and keeps its picture. */
private fun pictureOf(shot: Shot) {
    val account = ReaderCommentsAccount()
    val app = openApp(
        shot.copy(tab = TopLevelDestination.Write),
        GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account),
    )
    app.lookFor("the comments of ${shot.name}") { app.showsPart("Mara Lin") }
    app.savePicture(shot.name)
    app.close()
}

/** The phone and the tablet, by day, at night and with the largest text. */
fun walkThroughReaderComments() {
    val one = Shot("reader-comments", route = AppRoute.ReaderComments)
    pictureOf(one)
    pictureOf(one.copy(name = "reader-comments-night", device = Device.PhoneNight))
    pictureOf(one.copy(name = "reader-comments-large", device = Device.TallPhone, textSize = LARGEST_TEXT))
    pictureOf(one.copy(name = "reader-comments-tablet", device = Device.UprightTablet))
    pictureOf(one.copy(name = "tablet-reader-comments", device = Device.TabletNight))
}
