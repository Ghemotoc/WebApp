/*
 * Empty pages and the pages of a visitor (S1-E16-54, S1-E16-80): one shape, its buttons under each other at
 * the foot with one width, and a visitor asked to join once. It takes the pictures too.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over the sample answers, some of them made empty.
 */
package tech.ghemotoc.android.pictures

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlin.time.Clock
import kotlin.time.Duration.Companion.days
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MemoryDeviceStore
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.settings.LanguageViewModel

private const val LARGEST = 2f
private const val SHELF = "00000000-0000-4000-9200-000000000001"
private val looks = listOf("" to Device.Phone, "-night" to Device.PhoneNight, "-tablet" to Device.Tablet)

/** What a member with nothing on the shelves gets from the database. */
internal val nothingYet = mapOf(
    "my_reading_lists {}" to "[]",
    "my_conversations {}" to "[]",
    "my_notifications {}" to """{"unread":0,"has_more":false,"notifications":[]}""",
    "my_unread_notification_count {}" to "0",
    "my_follows {}" to """{"tags":[],"genres":[],"stories":[],"writers":[]}""",
    """reading_list {"list_id":"$SHELF"}""" to
        """{"id":"$SHELF","name":"Rainy days","owner":{"handle":"teacher","pen_name":null},"covers":[],"is_own":true,"entries":[],"is_public":false,"story_count":0}""",
    """browse_stories {"list_key":"$SHELF","list_kind":"reading_list"}""" to """{"total":0,"stories":[],"popular_in":null}""",
)

private fun open(shot: Shot, person: String): OpenApp {
    val database = SampleDatabase(person, live = null, instead = nothingYet)
    return openApp(shot, GhemotocBackend.forTesting(FixedSession(isSignedIn = person != "visitor"), database, files = SamplePhotos, tables = database))
}

private fun SemanticsNode.words(): String = config.getOrNull(SemanticsProperties.Text).orEmpty().joinToString(" ") { it.text }

private fun SemanticsNode.width(): Int = (size.width / layoutInfo.density.density + 0.5f).toInt()

/** The controls with exactly these words. */
private fun OpenApp.buttons(words: String): List<SemanticsNode> =
    controls.filter { it.words() == words && SemanticsActions.OnClick in it.config }

/** Everything about the empty pages, in one go. */
internal fun walkThroughTheEmptyPages() {
    aVisitorIsAskedToJoinOnce()
    writeWaitsForTheEmail()
    onlyTheLogInTabHasBothButtons()
    buttonsStandUnderEachOther()
    aVisitorReachesSettingsFromLogIn()
    aVisitorSeesOnlyWhatWorks()
    aVisitorsLanguageStaysOnThePhone()
    picturesOfMembersEmptyPages()
}

private fun aVisitorIsAskedToJoinOnce() {
    val home = open(Shot("visitor-pages"), "visitor")
    assertTrue(home.buttons("Join free").isEmpty(), "Home has no bar with Join free.")
    home.close()
    listOf(TopLevelDestination.Library, TopLevelDestination.Write).forEach { tab ->
        looks.forEach { (look, device) ->
            val app = open(Shot("visitor-pages", tab, device = device), "visitor")
            app.lookFor("the button on $tab") { app.buttons("Join free").size == 1 }
            val expected = if (device == Device.Tablet) 320 else 326
            assertEquals(expected, app.buttons("Join free").single().width(), "As wide as the words on a phone.")
            app.savePicture("empty-visitor-${tab.route}$look")
            app.close()
        }
        val large = open(Shot("visitor-pages", tab, device = Device.SmallPhone, textSize = LARGEST, language = "de"), "visitor")
        large.savePicture("empty-visitor-${tab.route}-largest")
        large.scrollToFoot()
        large.savePicture("empty-visitor-${tab.route}-largest-foot")
        large.close()
    }
}

/** Somebody who joined here and hasn't opened the link yet (S1-E16-66). */
private fun writeWaitsForTheEmail() {
    looks.forEach { (look, device) ->
        val app = openWaiting(Shot("visitor-pages", TopLevelDestination.Write, device = device))
        app.lookFor("the button that sends again") { app.buttons("Send the link again").size == 1 }
        assertTrue(app.buttons("Join free").isEmpty(), "Write doesn't ask somebody who joined to join again.")
        app.savePicture("empty-confirm-email$look")
        app.close()
    }
    val large = openWaiting(Shot("visitor-pages", TopLevelDestination.Write, device = Device.SmallPhone, textSize = LARGEST, language = "de"))
    large.savePicture("empty-confirm-email-largest")
    large.scrollToFoot()
    large.savePicture("empty-confirm-email-largest-foot")
    large.close()
    val app = openWaiting(Shot("visitor-pages", TopLevelDestination.Write))
    app.lookFor("the way to another email") { app.buttons("Use another email").size == 1 }
    app.tapOn("Send the link again")
    // The pretend service fails, and the person reads the same words as after a sent link.
    app.lookFor("the one answer") { app.controls.none { it.words() == "Send the link again" } }
    app.savePicture("empty-confirm-email-sent")
    app.tapOn("Use another email")
    app.lookFor("the page to join") { app.buttons("Use another email").isEmpty() }
    app.savePicture("empty-confirm-email-other")
    app.close()
}

/** The app opened again on a phone that kept an address today. */
private fun openWaiting(shot: Shot): OpenApp {
    val database = SampleDatabase("visitor", live = null, instead = nothingYet)
    val today = Clock.System.now().epochSeconds / 1.days.inWholeSeconds
    val phone = MemoryDeviceStore().apply { write("waiting-link", "$today lia.writes@example.com") }
    val session = FixedSession(isSignedIn = false)
    return openApp(shot, GhemotocBackend.forTesting(session, database, files = SamplePhotos, tables = database, neverBackedUp = phone))
}

private fun onlyTheLogInTabHasBothButtons() = looks.forEach { (look, device) ->
    val app = open(Shot("visitor-pages", TopLevelDestination.Profile, device = device), "visitor")
    app.lookFor("both buttons") { app.buttons("Join free").size == 1 }
    app.savePicture("empty-visitor-log-in$look")
    app.close()
}

private fun buttonsStandUnderEachOther() {
    val app = open(Shot("visitor-pages", TopLevelDestination.Profile), "visitor")
    app.lookFor("both buttons") { app.buttons("Join free").size == 1 }
    val join = app.buttons("Join free").single()
    val logIn = app.buttons("Log in").first { it.width() == join.width() }
    assertEquals(join.positionInRoot.x, logIn.positionInRoot.x)
    assertTrue(logIn.positionInRoot.y > join.positionInRoot.y, "Log in stands under Join free.")
    app.close()
}

/** The gear on Log in leads to the pages that need no account, and Back returns to Log in (S1-E16-75). */
private fun aVisitorReachesSettingsFromLogIn() {
    val app = open(Shot("visitor-pages", TopLevelDestination.Profile), "visitor")
    app.lookFor("the page to log in") { app.buttons("Join free").size == 1 }
    listOf("Appearance", "Language", "Help and support", "Legal").forEach { page ->
        app.tapOn("Settings")
        app.lookFor("the list of settings") { app.buttons("Join free").isEmpty() }
        app.savePicture("visitor-settings")
        app.tapOn(page)
        app.savePicture("visitor-settings-${page.substringBefore(" ").lowercase()}")
        assertTrue(app.buttons("Try again").isEmpty(), "$page opens without an account.")
        app.pressBack()
        app.pressBack()
        app.lookFor("Log in again after $page") { app.buttons("Join free").size == 1 }
    }
    app.close()
    val large = open(Shot("visitor-pages", TopLevelDestination.Profile, device = Device.SmallPhone, textSize = LARGEST, language = "de"), "visitor")
    large.savePicture("empty-visitor-log-in-largest")
    large.close()
}

/** What needs an account isn't offered to a visitor: requests, bug reports, languages of stories (S1-E16-75). */
private fun aVisitorSeesOnlyWhatWorks() {
    val memberRows = listOf("Ask for help", "Support requests", "Report a bug", "Languages", "Try again")
    listOf(SettingsPage.Help, SettingsPage.HelpCenter, SettingsPage.ContactUs, SettingsPage.Language).forEach { page ->
        val app = open(Shot("visitor-pages", TopLevelDestination.Profile, AppRoute.SettingsPart(page)), "visitor")
        app.lookFor("$page without the members' rows") { memberRows.all { app.buttons(it).isEmpty() } }
        app.savePicture("visitor-${page.pageName}")
        app.close()
    }
}

/** Without an account there is nothing to save to, so no "Try again to save it to the account" (S1-E16-75). */
private fun aVisitorsLanguageStaysOnThePhone() {
    val database = SampleDatabase("visitor", live = null, instead = nothingYet)
    val visitor = LanguageViewModel(GhemotocBackend.forTesting(FixedSession(isSignedIn = false), database, tables = database))
    visitor.save("sv")
    letItSettle()
    assertFalse(visitor.hasFailed.value, "A visitor's language is kept on the phone, and nothing failed.")
}

private fun picturesOfMembersEmptyPages() {
    val pages = listOf(
        "teacher" to Shot("empty-shelves", TopLevelDestination.Library),
        "teacher" to Shot("empty-shelf", route = AppRoute.Shelf(SHELF)),
        "teacher" to Shot("empty-following", route = AppRoute.Following),
        "teacher" to Shot("empty-blocked", route = AppRoute.SettingsPart(SettingsPage.BlockedAccounts)),
        "blocker" to Shot("empty-write", TopLevelDestination.Write),
        "forums" to Shot("empty-forum", route = AppRoute.Forum("playwrights")),
        "classes" to Shot("empty-class", route = AppRoute.ClassStories("class-7a")),
        "newcomer" to Shot("empty-class-no-story", route = AppRoute.ClassStories("class-8b")),
        "inbox" to Shot("empty-notifications", route = AppRoute.Inbox),
        "inbox" to Shot("empty-messages", route = AppRoute.Inbox, taps = listOf("Messages")),
    )
    pages.forEach { (person, shot) ->
        (looks + ("-largest" to Device.SmallPhone)).forEach { (look, device) ->
            val isLargest = look == "-largest"
            val app = open(shot.copy(device = device, textSize = if (isLargest) LARGEST else 1f), person)
            if (shot.taps.isNotEmpty()) app.measureParts()
            shot.taps.forEach { app.tapOn(it) }
            app.savePicture("${shot.name}$look")
            app.close()
        }
    }
}
