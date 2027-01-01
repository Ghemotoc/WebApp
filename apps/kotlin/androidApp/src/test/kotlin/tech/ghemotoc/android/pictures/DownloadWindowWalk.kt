/*
 * Downloads a classic from its page the way a finger does: the choices, the chapter list, the count,
 * a lost connection, and the finished file (S1-E16-32), and takes the pictures of those windows.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over ClassicAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import android.content.Intent
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute

private const val LARGEST = 2f
private const val CHAPTERS = 40

private val names = listOf(
    "M. Myriel", "M. Myriel Becomes M. Welcome", "A Hard Bishopric for a Good Bishop", "Works Corresponding to Words",
    "Monseigneur Bienvenu Made His Cassocks Last Too Long", "Who Guarded His House for Him", "Cravatte", "Philosophy After Drinking",
)

/** A classic of forty chapters whose text arrives when the walk lets it. */
private class ClassicAccount : DatabaseCalls, TableReads {
    /** How many chapters may arrive. */
    val allowed = MutableStateFlow(CHAPTERS)

    /** True while the phone is offline. */
    @Volatile var isOffline = false
    @Volatile private var given = 0

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        val answer = when (name) {
            "get_story_page" -> storyJson
            "classic_download" -> FACTS
            "story_library_state" -> """{"shelf":null,"place":{"chapter_code":"c-3","percent":40,"kind_number":3}}"""
            "story_follow_state" -> """{"following":false,"follower_count":3}"""
            "get_chapter" -> chapter(args) ?: return DataResult.Failure(DataProblem.Offline)
            // The frame around the page asks for more, such as the count on Inbox.
            else -> return DataResult.Failure(DataProblem.ServerError)
        }
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    /** The next chapter once it may come, or null while offline. */
    private suspend fun chapter(args: JsonObject?): String? {
        if (isOffline) return null
        given += 1
        val turn = given
        allowed.first { it >= turn || isOffline }
        if (isOffline) return null
        val code = args.orEmpty().values.mapNotNull { it.jsonPrimitive.contentOrNull }.first { it.startsWith("c-") }
        val number = code.removePrefix("c-")
        return """{"story":{"slug":"miserables","title":"Les Misérables","language_code":"en","writer":{"display_name":"ghemotoc","handle":"ghemotoc"}},
            "id":"$code","code":"$code","title":"${titleOf(number.toInt())}","number":$number,"kind":"chapter","kind_number":$number,"total":$CHAPTERS,
            "minutes_to_read":1,"published_at":"2026-12-11T10:00:00+00:00","needs_sign_in":false,"is_teaser":false,"text_continues":false,
            "body":"In 1815, M. Myriel was **Bishop** of D."}"""
    }

    /** Starts counting again, and lets [count] chapters through. */
    fun allow(count: Int) {
        given = 0
        allowed.value = count
    }

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> = DataResult.Success(emptyList())

    override suspend fun <R> rowsWhere(table: String, columns: String, column: String, value: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(emptyList())

    private companion object {
        const val FACTS = """{"version":"v1","page_text":"free_source","source_title":"Les Misérables",
            "source_url":"https://en.wikisource.org/wiki/Les_Mis%C3%A9rables","licence_name":null,"licence_url":null,
            "author":{"name":"Victor Hugo","is_collection":false},"is_translation":true,"original_language":"fr",
            "translator_name":"Isabel Hapgood","first_published_year":1862}"""

        fun titleOf(number: Int) = names.getOrElse(number - 1) { "Part $number of the Road" }

        val storyJson = """{"id":"id-mis","slug":"miserables","title":"Les Misérables",
            "blurb":"Jean Valjean leaves prison after nineteen years for stealing bread. A bishop's kindness gives him a second life.",
            "language_code":"en","category_slug":"fiction","tags":[],"completion_status":"completed","comments_enabled":true,
            "cover":{"kind":"automatic"},"first_published_at":"2025-11-02T10:00:00+00:00","is_owner":false,"is_public":true,
            "writer":{"display_name":"ghemotoc","handle":"ghemotoc","bio":"","classic_author":{"name":"Victor Hugo"}},
            "chapters":[${(1..CHAPTERS).joinToString(",") {
            """{"code":"c-$it","number":$it,"kind":"chapter","kind_number":$it,"title":"${titleOf(it)}","status":"published","word_count":1000,
                "published_at":"2026-12-10T10:00:00+00:00"}"""
        }}],"labels":{"rating":"13_plus","is_fan_fiction":false,"is_parody":false,"deals_with_abuse_or_coercion":false,
            "content_note":"","ai_disclosure":"no_ai","ai_undisclosed_labelled":false}}"""
    }
}

private fun open(account: ClassicAccount, shot: Shot, isSignedIn: Boolean = true): OpenApp {
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn), account, tables = account)
    return openApp(shot.copy(route = AppRoute.Story("miserables")), backend)
}

/** What the page brings can be found only once it is drawn, so it is drawn while the walk waits. */
private fun OpenApp.waitForTheButton(name: String) = waitFor("the button $name") {
    measureParts()
    shows(name)
}

/** The button, every step of the window and the ways it ends. */
fun walkThroughTheDownloadWindow() {
    downloadABook()
    loseTheConnection()
    pictureTheDownload()
}

/** The book is made while the count goes up; Stop saves nothing. */
private fun downloadABook() {
    val account = ClassicAccount()
    val app = open(account, Shot("download"))
    app.waitForTheButton("Download")
    app.savePicture("download-page")
    app.tapOn("Download")
    app.savePicture("download-whole")

    // Step 1: one chapter starts at the one being read, and the list finds another.
    app.tapOn("One chapter")
    app.waitFor("the chapter being read") { app.showsPart(names[2]) }
    app.savePicture("download-one")
    app.tapOn("Chapter")
    app.waitFor("the list") { app.showsPart(names[3]) }
    app.savePicture("download-chapters")
    app.typeAndSend("cassocks")
    app.waitFor("the one that was looked for") { app.showsPart(names[4]) && !app.showsPart(names[3]) }
    app.typeAndSend("nowhere")
    app.waitFor("that nothing matches") { app.shows("Nothing matches “nowhere”.") }
    app.savePicture("download-chapters-none")
    app.typeAndSend("5")
    app.measureParts()
    app.tapOn("5. ${names[4]}")
    app.waitFor("the choices with the new chapter") { app.showsPart(names[4]) && app.showsPart("The whole book") }

    // Step 2: the whole book, stopped half way.
    app.tapOn("The whole book")
    account.allow(12)
    app.tapOn("Download EPUB")
    app.waitFor("the count") { app.shows("Stop") }
    app.waitFor("the count a screen reader hears") { app.showsPart("12 of $CHAPTERS") }
    app.savePicture("download-working")
    app.tapOn("Stop")
    app.waitFor("the choices again") { app.shows("Download EPUB") }

    // Step 3: made to the end, then opened by another app.
    account.allow(CHAPTERS)
    app.tapOn("Download EPUB")
    app.waitFor("the file") { app.showsPart("Les Miserables.epub is ready") }
    app.measureParts()
    app.savePicture("download-ready")
    app.tapOn("Open")
    assertEquals(Intent.ACTION_VIEW, app.startedActivity()?.action)
    app.close()
}

/** Without a connection nothing is saved, and Try again carries on with the same choices. */
private fun loseTheConnection() {
    val account = ClassicAccount().apply { isOffline = true }
    val app = open(account, Shot("download-offline"))
    app.tapOn("Download")
    app.tapOn("Download EPUB")
    app.waitFor("that there is no connection") { app.showsPart("No connection") }
    app.measureParts()
    app.savePicture("download-offline")

    account.isOffline = false
    account.allow(20)
    app.tapOn("Try again")
    app.waitFor("the count") { app.showsPart("20 of $CHAPTERS") }
    account.isOffline = true
    account.allowed.value = CHAPTERS
    app.waitFor("where it stopped") { app.showsPart("The download stopped at chapter") }
    app.measureParts()
    app.savePicture("download-stopped")
    app.close()
}

/** The page and the window on other screens and in the languages with the longest words. */
private fun pictureTheDownload() {
    val visitor = open(ClassicAccount(), Shot("download-visitor"), isSignedIn = false)
    visitor.waitForTheButton("Download")
    assertFalse(visitor.shows("Add to shelf"))
    visitor.savePicture("download-page-visitor")
    visitor.close()

    val shots = listOf(
        Shot("night", device = Device.PhoneNight) to listOf("Download", "One chapter"),
        Shot("tablet", device = Device.Tablet) to listOf("Download", "One chapter"),
        Shot("largest", textSize = LARGEST) to listOf("Download", "One chapter"),
        Shot("small", device = Device.SmallPhone) to listOf("Download", "One chapter"),
        Shot("de", language = "de") to listOf("Herunterladen"),
        Shot("ro", language = "ro") to listOf("Descarcă"),
    )
    shots.forEach { (shot, taps) ->
        val app = open(ClassicAccount(), shot)
        app.waitForTheButton(taps.first())
        app.savePicture("download-page-${shot.name}")
        taps.forEach { app.tapOn(it) }
        app.savePicture("download-window-${shot.name}")
        app.close()
    }
}
