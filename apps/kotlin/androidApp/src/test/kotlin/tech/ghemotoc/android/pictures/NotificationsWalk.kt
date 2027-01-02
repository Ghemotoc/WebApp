/*
 * Turns notifications on in the real app (S1-E16-42): the question after a follow, a no that stays a
 * no, the switch in Settings, and the page behind a pressed notification.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over recorded answers, and a phone that says what the step needs.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.android.notifying.PressedNotification
import tech.ghemotoc.android.notifying.PressedNotifications
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.PhoneAddressSource
import tech.ghemotoc.data.PhonePermission
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val QUESTION = "Want to hear about new chapters?"
private const val SWITCH = "New and last chapters"
/** The reason is read together with its switch. */
private const val OFF_THERE = "$SWITCH Notifications from ghemotoc are off in the device settings."

/** What the recorded answers don't have: the feature is on, and the story isn't followed yet. */
private val ANSWERS = mapOf(
    "feature_flags?key,is_enabled" to """[{"key":"phone_notifications","is_enabled":true}]""",
    """story_follow_state {"story_slug":"long"}""" to """{"follower_count":3,"following":false}""",
    """follow_story {"should_follow":true,"story_slug":"long"}""" to """{"follower_count":4,"following":true}""",
    """save_phone_address {"phone_address":"test","phone_platform":"android"}""" to "true",
    "delete_phone_address {}" to "true",
    "my_notifications {}" to """{"unread":1,"has_more":false,"notifications":[{"id":"n1","kind":"new_chapter",
        "at":"2027-01-02T10:00:00+00:00","actors":[{"handle":"inkwolf","display_name":"inkwolf"}],"actor_count":1,
        "story":{"slug":"long","title":"The salt mine choir"},"chapter":{"code":"c1","position":2,"kind_number":2}}]}""",
    """mark_notifications_read {"notification_ids":["n1"]}""" to "1",
)

/** A phone that answers as told. */
private class ToldPhone(var allowed: PhonePermission) : PhoneAddressSource {
    override val platform = "android"
    override val isReady = true
    override suspend fun permission() = allowed
    override suspend fun askPermission() = allowed == PhonePermission.Allowed
    override fun openPhoneSettings() = Unit
    override suspend fun address() = "test"
    override suspend fun forget() = Unit
}

/** Opens the app as [shot] says on a phone that says [allowed]. */
private fun openOn(allowed: PhonePermission, person: String, shot: Shot): Pair<OpenApp, GhemotocBackend> {
    val database = SampleDatabase(person, live = null, instead = ANSWERS)
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, files = SamplePhotos, tables = database)
    backend.phoneNotifications.connect(ToldPhone(allowed))
    return openApp(shot, backend) to backend
}

private fun storyPage(name: String) = Shot(name, TopLevelDestination.Library, AppRoute.Story("long"))

private fun settingsPage(name: String) =
    Shot(name, TopLevelDestination.Profile, AppRoute.SettingsPart(SettingsPage.Notifications))

/** The whole walk; each step fails with its own words. */
fun walkWithTheNotifications() {
    theQuestionComesOnce()
    theSwitchInSettings()
    aPressOpensTheChapter()
    notificationsOnOtherScreens()
}

private fun theQuestionComesOnce() {
    val (app, backend) = openOn(PhonePermission.Allowed, "story-pages", storyPage("notify-ask"))
    app.press("More options")
    app.press("Follow story")
    app.waitFor("the question") { app.shows(QUESTION) }
    app.savePicture("notify-ask")
    app.press("No thanks")
    app.waitFor("no question") { !app.shows(QUESTION) }
    backend.phoneNotifications.followed()
    letItSettle()
    assertFalse(app.shows(QUESTION))
    app.close()
}

private fun theSwitchInSettings() {
    val (app, backend) = openOn(PhonePermission.Allowed, "settings-pages", settingsPage("notify-settings"))
    app.waitFor("the switch") { app.shows(SWITCH) }
    app.savePicture("notify-settings-off")
    app.press(SWITCH)
    app.waitFor("on") { backend.phoneNotifications.state.value.isOn }
    letItSettle()
    app.savePicture("notify-settings-on")
    app.close()

    // The phone says no: the page says where to change that.
    val (blocked, _) = openOn(PhonePermission.Refused, "settings-pages", settingsPage("notify-blocked"))
    blocked.waitFor("the reason") { blocked.shows(OFF_THERE) }
    assertTrue(blocked.shows("Open device settings"))
    blocked.savePicture("notify-settings-blocked")
    blocked.close()
}

private fun aPressOpensTheChapter() {
    val database = SampleDatabase("story-pages", live = null, instead = ANSWERS)
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database, tables = database)
    val app = openApp(Shot("notify-press"), backend)
    PressedNotifications.waiting.value = PressedNotification("n1", isSeveral = false)
    // No answers are kept for that chapter: what the app asks for names the page it opened.
    app.waitFor("the chapter") { database.missing.any { it.startsWith("get_chapter ") && "\"c1\"" in it } }
    assertNull(PressedNotifications.waiting.value)
    app.close()
}

private fun notificationsOnOtherScreens() {
    listOf(
        storyPage("notify-ask-tablet").copy(device = Device.Tablet),
        storyPage("notify-ask-night").copy(device = Device.PhoneNight),
        storyPage("notify-ask-large").copy(device = Device.SmallPhone, textSize = 2f),
    ).forEach { shot ->
        val (app, backend) = openOn(PhonePermission.Allowed, "story-pages", shot)
        app.waitFor("the offer") { backend.phoneNotifications.state.value.isOffered }
        backend.phoneNotifications.followed()
        app.waitFor("the question") { app.shows(QUESTION) }
        app.savePicture(shot.name)
        app.close()
    }
    val page = settingsPage("notify-blocked-large").copy(device = Device.SmallPhone, textSize = 2f)
    val (app, _) = openOn(PhonePermission.Refused, "settings-pages", page)
    app.waitFor("the reason") { app.shows(OFF_THERE) }
    app.savePicture(page.name)
    app.close()
}
