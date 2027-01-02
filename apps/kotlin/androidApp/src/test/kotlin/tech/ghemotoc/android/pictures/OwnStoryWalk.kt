/*
 * Starts a story, changes it, deletes it and brings it back, the way a finger and a keyboard do
 * (S1-E16-35), and takes the pictures of those windows.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over OwnStoryAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val LARGEST = 2f
private const val STORY = "Harbor lights"

/** Words on the page of settings that no window over it has. */
private const val ON_PAGE = "Delete story"

private fun open(account: OwnStoryAccount, shot: Shot): OpenApp =
    openApp(shot.copy(tab = TopLevelDestination.Write), GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account))

/** Everything this story adds, in one go. */
fun walkThroughOwnStories() {
    startAStory()
    changeDeleteAndRestoreIt()
    ratePoem()
    pictureTheSettings()
}

/** From nothing written to the first chapter; each step says what it misses and keeps what was typed. */
private fun startAStory() {
    val account = OwnStoryAccount()
    val app = open(account, Shot("new-story"))
    app.tapOn("New story")
    app.waitFor("the first step") { app.shows("Fiction") }
    app.tapOn("Next")
    app.waitFor("what is missing") { app.shows("Pick one to go on.") }
    app.tapOn("Fiction")
    app.savePicture("new-story-1-kind")
    app.tapOn("Next")

    app.waitFor("the second step") { app.shows("Title") }
    app.tapOn("Next")
    app.savePicture("new-story-2-missing")
    app.type(STORY, "Title")
    app.type("A town that never sleeps.", "Blurb")
    app.tapOn("Add the genre Mystery")
    app.tapOn("Cosy")
    app.savePicture("new-story-2-about")
    // Closed by mistake: what was typed is still there.
    app.tapOn("Back")
    app.waitFor("the first step again") { app.shows("Fiction") }
    app.tapOn("Next")
    app.waitFor("the words again") { app.holdsText(STORY) }
    app.tapOn("Next")

    app.waitFor("the cover") { app.shows("Big title") }
    app.savePicture("new-story-3-cover")
    app.tapOn("Next")
    app.waitFor("the readers") { app.showsPart("Unlisted") }
    app.savePicture("new-story-4-readers")
    app.tapOn("Next")
    app.waitFor("the labels") { app.shows("No AI") }
    app.savePicture("new-story-5-labels")
    app.tapOn("Create and write chapter one")
    app.savePicture("new-story-5-missing")
    assertEquals(null, account.story, "Nothing is made without a rating.")
    app.tapOn("Everyone")
    app.tapOn("No AI")
    app.tapOn("Create and write chapter one")
    app.waitFor("the first chapter") { app.shows("Chapter text") }
    assertEquals(STORY, account.has("title"))
    assertEquals("[\"mystery\"]", account.story?.get("genre_slugs").toString(), "The genre goes with the story.")
    assertEquals("[\"cosy\"]", account.story?.get("mood_slugs").toString(), "The mood goes with the story.")
    app.close()
}

/** A choice saves with the tap, words with the button, and a deleted story comes back. */
private fun changeDeleteAndRestoreIt() {
    val account = OwnStoryAccount(storyRow(STORY))
    val app = open(account, Shot("story-settings"))
    app.tapOn(STORY)
    app.tapOn("Story settings")
    app.waitFor("the settings") { app.shows(ON_PAGE) }

    // Step 1: a tap on a choice saves it and closes the window.
    app.tapOn("Who can read it")
    app.savePicture("story-settings-readers")
    app.tapOn("Private")
    app.waitFor("the saved choice") { account.has("visibility") == "private" }
    app.waitFor("the page again") { app.shows(ON_PAGE) }

    // Step 2: without a connection the window stays open with the words in it.
    account.isOffline = true
    app.tapOn("Title")
    app.type("Harbor nights", "Title")
    app.tapOn("Save changes")
    app.waitFor("why it didn't save") { app.holdsText("Harbor nights") && app.showsPart("Try again") }
    assertEquals(STORY, account.has("title"))
    app.savePicture("story-settings-title-offline")
    account.isOffline = false
    app.tapOn("Save changes")
    app.waitFor("the saved title") { account.has("title") == "Harbor nights" && app.shows(ON_PAGE) }

    // Step 3: the other windows open, and a turned phone keeps what isn't saved yet.
    pictureWindows(app)
    turnWithATag(app)

    // Step 4: the title has to be typed before the story goes.
    app.tapOn("Delete story")
    app.waitFor("the question") { app.shows("Keep the story") }
    app.tapOn("Delete the story")
    assertTrue(app.showsPart("Type the title exactly"), "The window says what is missing.")
    assertFalse("delete_my_story" in account.sent, "Nothing is deleted yet.")
    app.savePicture("story-settings-delete")
    app.type("Harbor nights", "Type the title to delete it")
    app.tapOn("Delete the story")
    app.waitFor("Write with the news") { app.showsPart("Story deleted.") && !app.shows(ON_PAGE) }
    app.savePicture("write-story-deleted")

    // Step 5: Undo brings it back.
    app.tapOn("Undo")
    app.waitFor("the story again") { "restore_my_story" in account.sent && app.shows("Harbor nights") }
    app.close()
    restoreFromTheList()
}

/** The windows that need no walk of their own, each closed again. */
private fun pictureWindows(app: OpenApp) {
    val windows = listOf(
        "Blurb", "Cover", "Category", "Genres", "Moods", "Tags", "Set in", "Status", "Read on", "Hidden in", "Share with a class",
        "Who can comment", "Pause new comments", "Rating", "Labels", "AI",
    )
    windows.forEach { name ->
        app.tapOn(name)
        app.waitFor("the window $name") { app.shows("Close") }
        app.savePicture("story-settings-${name.lowercase().replace(' ', '-')}")
        app.tapOn("Close")
        app.waitFor("the page after $name") { app.shows(ON_PAGE) }
    }
}

/** A tag that was added stays when the phone turns, and goes when the window closes without saving. */
private fun turnWithATag(app: OpenApp) {
    app.tapOn("Tags")
    app.typeWords("lighthouse,")
    app.waitFor("the new tag") { app.showsPart("lighthouse") }
    app.turn()
    app.waitFor("the tag after turning") { app.showsPart("lighthouse") && app.shows("Save changes") }
    app.tapOn("Close")
    app.waitFor("the page after turning") { app.shows(ON_PAGE) }
    app.tapOn("Tags")
    app.waitFor("the window as it was saved") { app.shows("Save changes") && !app.showsPart("lighthouse") }
    app.tapOn("Close")
    app.waitFor("the page again") { app.shows(ON_PAGE) }
}

/** A story deleted days ago waits in Recently deleted. */
private fun restoreFromTheList() {
    val account = OwnStoryAccount(storyRow(STORY))
    val app = open(account.apply { deletedOn(java.time.Instant.now().minusSeconds(DAYS_AGO).toString()) }, Shot("deleted"))
    app.tapOn("Recently deleted")
    app.waitFor("its day") { app.showsPart("one for good on") }
    app.savePicture("write-recently-deleted")
    app.tapOn("Undo")
    app.waitFor("the story again") { app.shows(STORY) && !app.shows("Recently deleted") }
    app.close()
}

/** Five days in seconds. */
private const val DAYS_AGO = 5L * 24 * 60 * 60

/** A poem gets a higher rating than its book. */
private fun ratePoem() {
    val account = OwnStoryAccount(storyRow(STORY, category = "poetry"))
    val app = open(account, Shot("poem", route = AppRoute.StoryChapters("harbor")))
    app.tapOn("Options for 1. The lamp")
    app.tapOn("Rating")
    app.waitFor("the ratings") { app.showsPart("Same as the book") }
    app.savePicture("poem-rating")
    app.tapOn("Young Adult")
    app.waitFor("the saved rating") { account.sent["set_chapter_rating"]?.get("new_rating")?.toString() == "\"16_plus\"" }
    app.close()
}

/** The page and the widest windows on other devices, at night and with long words in large text. */
private fun pictureTheSettings() {
    val page = Shot("story-settings", route = AppRoute.StorySettings("harbor"))
    val looks = listOf(
        page,
        page.copy(name = "story-settings-night", device = Device.PhoneNight),
        page.copy(name = "story-settings-tablet", device = Device.Tablet),
        page.copy(name = "story-settings-foot", isAtFoot = true),
        page.copy(name = "story-settings-de-large", language = "de", textSize = LARGEST),
        page.copy(name = "story-settings-cover-tablet", device = Device.Tablet, taps = listOf("Cover")),
        page.copy(name = "story-settings-cover-large", device = Device.SmallPhone, textSize = LARGEST, taps = listOf("Cover")),
        page.copy(name = "story-settings-cover-night", device = Device.PhoneNight, taps = listOf("Cover")),
        page.copy(name = "story-settings-set-in-ro", language = "ro", taps = listOf("Are loc în")),
        page.copy(name = "story-settings-delete-large", device = Device.SmallPhone, textSize = LARGEST, taps = listOf("Delete story")),
        Shot("new-story-tablet", device = Device.Tablet, taps = listOf("New story", "Fiction")),
        Shot("new-story-de-large", language = "de", textSize = LARGEST, taps = listOf("Neue Geschichte")),
        Shot("new-story-night", device = Device.PhoneNight, taps = listOf("New story", "Fiction")),
    )
    looks.forEach { shot ->
        val app = open(OwnStoryAccount(storyRow(STORY)), shot)
        app.measureParts()
        if (shot.isAtFoot) app.scrollToFoot()
        shot.taps.forEach { app.tapOn(it) }
        app.savePicture(shot.name)
        app.close()
    }
}
