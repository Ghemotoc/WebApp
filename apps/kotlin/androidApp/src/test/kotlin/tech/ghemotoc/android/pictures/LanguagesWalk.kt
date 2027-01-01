/*
 * Adds a language to a story, translates a chapter, removes the language and brings an earlier
 * version of a chapter back, the way a finger and a keyboard do (S1-E16-40), with pictures.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over LanguagesAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f
private const val SECOND_FIELD = "Translation of paragraph 2 of 3"

private fun open(account: LanguagesAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

/** Everything this story adds, in one go. */
fun walkThroughLanguages() {
    addALanguage()
    translateAChapter()
    startAChapterAndRemoveTheLanguage()
    bringAVersionBack()
    pictureLanguagesInOtherLooks()
}

/** What is missing is said beside each field; the new language opens its chapters. */
private fun addALanguage() {
    val account = LanguagesAccount()
    val app = open(account, Shot("story-languages", route = AppRoute.StoryLanguages("harbor")))
    app.lookFor("the languages") { app.showsPart("1 of 3 chapters") }
    app.savePicture("story-languages")
    app.tapOn("Add a language")
    app.tapOn("Add the language")
    app.lookFor("what is missing") { app.showsPart("Choose a language.") && app.showsPart("Add a title in that language.") }
    app.savePicture("story-languages-add-missing")
    app.tapOn("Language Choose a language")
    app.lookFor("the names") { app.showsPart("Swedish") }
    assertFalse(app.shows("Romanian"), "A language the story has isn't offered again.")
    app.savePicture("story-languages-add-pick")
    app.tapOn("Swedish")
    app.type("Hamnens ljus", "Title in that language")
    app.savePicture("story-languages-add")

    // Without a connection the window stays open with the words in it.
    account.isOffline = true
    app.tapOn("Add the language")
    app.lookFor("why it wasn't added") { app.showsPart("wasn’t added") && app.holdsText("Hamnens ljus") }
    account.isOffline = false
    app.tapOn("Add the language")
    app.lookFor("its chapters") { app.showsPart("Not started") }
    assertEquals("Hamnens ljus", account.translations["sv"])
    app.close()
}

/** Each paragraph has a field; an empty one keeps the original's words, and an empty chapter can't go out. */
private fun translateAChapter() {
    val account = LanguagesAccount()
    val app = open(account, Shot("translate", route = AppRoute.TranslationChapters("harbor-ro")))
    app.lookFor("the chapters") { app.showsPart("Not started") }
    app.savePicture("translation-chapters")
    app.tapOn("1. The lamp")
    app.lookFor("the fields") { app.shows(SECOND_FIELD) }
    app.tapOn("Publish")
    app.lookFor("why it can't go out") { app.showsPart("Translate at least one paragraph") }
    app.savePicture("translate-chapter-empty")
    app.type("Nimeni de pe chei nu vorbea, pentru că lumina se stinsese.", SECOND_FIELD)
    app.lookFor("the save") { account.texts["ro1"].orEmpty().contains("Nimeni de pe chei") }
    assertTrue(account.texts.getValue("ro1").startsWith("The tide **turned** at nine."), "An empty field keeps the original's words.")
    app.leaveTheField()
    app.lookFor("how far it is") { app.showsPart("1 of 3 paragraphs") }
    assertFalse(app.showsPart("Translate at least one paragraph"))
    app.savePicture("translate-chapter")
    app.close()
}

/** A tap starts a chapter that has no translation; removing the language asks first. */
private fun startAChapterAndRemoveTheLanguage() {
    val account = LanguagesAccount()
    val app = open(account, Shot("translation-windows", route = AppRoute.StoryLanguages("harbor")))
    app.lookFor("the languages") { app.showsPart("1 of 3 chapters") }
    app.tapOn("Romanian")
    app.lookFor("the chapters") { app.showsPart("Not started") }
    account.isOffline = true
    app.tapOn("2. Low water")
    app.lookFor("why it didn't start") { app.showsPart("Couldn’t start the translation") }
    app.savePicture("translation-chapters-offline")
    account.isOffline = false
    app.tapOn("2. Low water")
    app.lookFor("the new chapter") { app.shows(SECOND_FIELD) }
    app.tapOn("Back")
    app.lookFor("the chapters again") { app.showsPart("Low water") }

    app.tapOn("Title and blurb")
    app.lookFor("the title") { app.holdsText("Luminile portului") }
    app.savePicture("translation-details")
    app.tapOn("Close")
    app.tapOn("Remove Romanian")
    app.lookFor("the question") { app.shows("Yes, remove") }
    app.savePicture("translation-remove")
    assertTrue("ro" in account.translations, "Nothing is removed yet.")
    app.tapOn("Yes, remove")
    app.lookFor("the languages without it") { "ro" !in account.translations && !app.showsPart("Romanian") }
    app.close()
}

/** A version opens to read, and Restore puts it in the draft. */
private fun bringAVersionBack() {
    val account = LanguagesAccount()
    val app = open(account, Shot("history", route = AppRoute.ChapterEditor("ch1")))
    app.lookFor("the chapter") { app.holdsText("The tide turned at nine.") || app.shows("Chapter text") }
    app.tapOn("More options")
    app.tapOn("History")
    app.lookFor("the versions") { app.showsPart("Updated") }
    app.savePicture("chapter-history")
    app.tapOn("Updated")
    app.lookFor("its words") { app.showsPart("Everybody on the pier") }
    app.savePicture("chapter-history-version")
    account.isOffline = true
    app.tapOn("Restore")
    app.lookFor("why it didn't come back") { app.showsPart("Couldn’t restore the version") }
    account.isOffline = false
    app.tapOn("Restore")
    app.lookFor("the draft with it") { app.showsPart("version is back in the draft") }
    assertEquals(EARLIER_TEXT, account.texts["ch1"])
    app.savePicture("chapter-history-restored")
    app.close()
}

/** The same pages on other devices, at night and with long words in large text. */
private fun pictureLanguagesInOtherLooks() {
    val languages = Shot("story-languages", route = AppRoute.StoryLanguages("harbor"))
    val chapters = Shot("translation-chapters", route = AppRoute.TranslationChapters("harbor-ro"))
    val translate = Shot("translate-chapter", route = AppRoute.TranslateChapter("ro1"))
    val history = Shot("chapter-history", route = AppRoute.ChapterHistory("ch1"))
    val nothing = Shot("chapter-history-empty", route = AppRoute.ChapterHistory("ro1"))
    val everyPage = listOf(languages, chapters, translate, history)
    val looks = everyPage.flatMap { page ->
        listOf(
            page.copy(name = "${page.name}-tablet", device = Device.Tablet),
            page.copy(name = "${page.name}-night", device = Device.PhoneNight),
            page.copy(name = "${page.name}-de-large", language = "de", textSize = LARGEST),
        )
    }
    (looks + nothing + translate.copy(name = "translate-chapter-upright", device = Device.UprightTablet)).forEach { shot ->
        val app = open(LanguagesAccount(), shot)
        app.measureParts()
        app.savePicture(shot.name)
        app.close()
    }
}
