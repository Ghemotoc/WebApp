/*
 * Downloads a story, the Story Atlas and the whole account the way a finger does, and looks inside
 * the files (S1-E16-41; boards D19, W01 and J13).
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over OwnFilesAccount.
 */
package tech.ghemotoc.android.pictures

import android.content.Intent
import java.io.ByteArrayInputStream
import java.io.File
import java.util.zip.ZipInputStream
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import org.robolectric.RuntimeEnvironment
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.atlas.AtlasPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val STORY = "Harbor lights"
private const val LARGEST = 2f

private fun open(account: OwnFilesAccount, shot: Shot): OpenApp =
    openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account, accountFiles = account))

private fun storyAccount() = OwnStoryAccount(storyRow(STORY)).let { OwnFilesAccount(it, it) }

private fun atlasAccount() = SampleDatabase("atlas-pages", live = null).let { OwnFilesAccount(it, it) }

private val settingsPage = Shot("own-files", TopLevelDestination.Write, AppRoute.StorySettings("harbor"))
private val atlasPage = Shot("own-files", TopLevelDestination.Write, AppRoute.Atlas("sample-5", AtlasPage.Home))
private val dataPage = Shot("own-files", TopLevelDestination.Profile, AppRoute.SettingsPart(SettingsPage.DownloadData))

/** Every download of a writer's own work. */
fun walkThroughOwnFiles() {
    downloadAStory()
    downloadAnAtlas()
    downloadTheAccount()
    pictureOwnFiles()
}

/** The whole story as Word, one chapter as Markdown, and what happens without a connection. */
private fun downloadAStory() {
    val account = storyAccount()
    val app = open(account, settingsPage)
    app.openDownload()
    app.savePicture("own-story-download")

    // Step 1: one chapter, picked from the list, as Markdown.
    app.tapOn("One chapter")
    app.lookFor("the first chapter") { app.showsPart("Chapter 1: The key") }
    app.tapOn("Chapter")
    app.lookFor("the list") { app.showsPart("Chapter 2: The storm") }
    app.savePicture("own-story-chapters")
    app.tapOn("Chapter 2: The storm")
    app.lookFor("the choices again") { app.shows("Markdown") }
    app.tapOn("Markdown")
    app.savePicture("own-story-one-chapter")
    app.tapOn("Download")
    app.lookFor("the file") { app.showsPart("harbor-2.md is ready") }
    app.savePicture("own-story-ready")
    val markdown = madeFile("harbor-2.md").readText()
    assertContains(markdown, "The storm")
    assertFalse("The key" in markdown, "Only the picked chapter goes in the file")
    app.tapOn("Open")
    assertEquals(Intent.ACTION_VIEW, app.startedActivity()?.action)
    app.close()

    // Step 2: the whole story as Word and as PDF.
    val again = open(account, settingsPage)
    again.openDownload()
    again.tapOn("Download")
    again.lookFor("the Word file") { again.showsPart("harbor.docx is ready") }
    val document = filesIn(madeFile("harbor.docx").readBytes()).getValue("word/document.xml")
    listOf("The key", "The storm", "Ștefan ran.").forEach { assertContains(document, it) }
    again.close()
    val asPdf = open(account, settingsPage)
    asPdf.openDownload()
    asPdf.tapOn("PDF")
    asPdf.tapOn("Download")
    asPdf.lookFor("the PDF") { asPdf.showsPart("harbor.pdf is ready") }
    assertEquals(3, DrawnPdf.savePages("own-story-pdf"), "A first page, then one for each chapter")
    asPdf.close()
}

/** The parts are ticked, one has to stay, and a refusal names no plan. */
private fun downloadAnAtlas() {
    val account = atlasAccount()
    val app = open(account, atlasPage)
    app.openAtlasDownload()
    app.savePicture("own-atlas-download")
    val parts = listOf("Cast", "Story world", "Ideas", "Storyline", "Chapter plans", "Marketing page")
    parts.forEach(app::tapOn)
    app.tapOn("Download PDF")
    app.lookFor("what is missing") { app.showsPart("Select at least one part.") }
    app.savePicture("own-atlas-no-part")
    parts.forEach(app::tapOn)

    // Without a connection the choices stay.
    account.problem = DataResult.Failure(DataProblem.Offline)
    app.tapOn("Download PDF")
    app.lookFor("that there is no connection") { app.showsPart("No connection") }
    account.problem = null
    account.mayAnswer.value = false
    app.tapOn("Try again")
    app.lookFor("the work") { app.shows("Stop") }
    app.savePicture("own-atlas-making")
    account.mayAnswer.value = true
    app.lookFor("the file") { app.showsPart(".pdf is ready") }
    app.savePicture("own-atlas-ready")
    assertEquals(1, bookFiles().count { it.name.startsWith("Harbor lights Atlas") })
    assertEquals(8, DrawnPdf.savePages("own-atlas-pdf"), "A first page, then one for each part that holds something")
    app.close()
}

/** The ZIP holds the guide first, the data, both stories with their plans, and the library. */
private fun downloadTheAccount() {
    val account = storyAccount()
    val app = open(account, dataPage)
    app.lookFor("the page") { app.shows("Ask for a copy") }
    app.savePicture("own-data")
    account.problem = DataResult.Failure(DataProblem.TooMany)
    app.tapOn("Ask for a copy")
    app.lookFor("why there is none") { app.showsPart("Try again later") }
    app.savePicture("own-data-too-many")
    account.problem = null
    account.mayAnswer.value = false
    app.tapOn("Ask for a copy")
    app.lookFor("the work") { app.showsPart("Making the copy") }
    app.savePicture("own-data-making")
    account.mayAnswer.value = true
    app.lookFor("the copy") { app.showsPart("The copy is ready") && app.showsPart("Until") }
    app.savePicture("own-data-ready")
    lookInside(checkNotNull(account.kept))
    app.close()
}

private fun lookInside(zip: ByteArray) {
    keepBytes("own-data.zip", zip)
    val files = filesIn(zip)
    val stories = listOf("harbor", "harbor-plan", "empty", "empty-plan").flatMap { listOf("stories/$it.docx", "stories/$it.pdf") }
    assertEquals(listOf("READ ME FIRST.txt", "data.json") + stories + "library.csv", files.keys.toList())

    val guide = files.getValue("READ ME FIRST.txt")
    assertContains(guide, "- blocks: The accounts you blocked. (empty)")
    assertContains(guide, "- library.csv: library shelves, as a spreadsheet.")
    assertFalse(Regex("""%\d|\{\{""").containsMatchIn(guide), "A blank was left open: $guide")

    val data = files.getValue("data.json")
    assertContains(data, "\n  \"user_id\": \"22222222-")
    assertContains(data, "/s/salt\"")
    assertContains(data, "\"link\": null")
    val library = files.getValue("library.csv")
    assertTrue(library.startsWith("\uFEFFShelf,Title,Writer,Link,Added on\r\n"), library)
    assertContains(library, "\"Salt, and \"\"smoke\"\"\"")
}

/** The windows at night, on a tablet, in the largest text and in the longest words. */
private fun pictureOwnFiles() {
    val shots = listOf(
        "night" to settingsPage.copy(device = Device.PhoneNight),
        "tablet" to settingsPage.copy(device = Device.Tablet),
        "large" to settingsPage.copy(textSize = LARGEST),
        "de" to settingsPage.copy(language = "de"),
    )
    shots.forEach { (name, shot) ->
        val download = if (shot.language == "de") "Herunterladen" else "Download"
        open(storyAccount(), shot).apply { openDownload(download) }.let {
            it.savePicture("own-story-download-$name")
            it.close()
        }
        open(atlasAccount(), atlasPage.copy(device = shot.device, textSize = shot.textSize)).takeIf { shot.language == "en" }?.let {
            it.openAtlasDownload()
            it.savePicture("own-atlas-download-$name")
            it.close()
        }
        open(storyAccount(), dataPage.copy(device = shot.device, textSize = shot.textSize, language = shot.language)).let {
            it.measureParts()
            it.savePicture("own-data-$name")
            it.close()
        }
    }
}

private fun OpenApp.openDownload(name: String = "Download") {
    lookFor("the row") { shows(name) }
    tapOn(name)
    lookFor("the choices") { shows("Markdown") }
}

private fun OpenApp.openAtlasDownload() {
    lookFor("the parts") { showsPart("Marketing") }
    scrollToFoot()
    tapOn("Download the Atlas")
    lookFor("the choices") { shows("Download PDF") }
}

/** The files the app has made, wherever its folder is. */
private fun bookFiles(): List<File> = RuntimeEnvironment.getApplication().cacheDir.walk().filter { it.isFile }.toList()

private fun madeFile(name: String): File = bookFiles().single { it.name == name }

/** Every file of a ZIP as text, in its order. */
private fun filesIn(zip: ByteArray): Map<String, String> = ZipInputStream(ByteArrayInputStream(zip)).use { open ->
    generateSequence { open.nextEntry }.associate { it.name to open.readBytes().decodeToString() }
}

/** Keeps a file beside the pictures, for a person to look at. */
private fun keepBytes(name: String, bytes: ByteArray) =
    File("build/screen-pictures/$name").apply { parentFile.mkdirs() }.writeBytes(bytes)
