/* What a pressed notification opens, and what the app reads from Android (S1-E16-42). */
package tech.ghemotoc.android.notifying

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.runTest
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.PhonePermission
import tech.ghemotoc.data.SessionRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.notifying.routeForNotification

private const val NOTES = """{"unread":1,"has_more":false,"notifications":[{"id":"n1","kind":"new_chapter",
    "at":"2027-01-02T10:00:00+00:00","actors":[{"handle":"inkwolf","display_name":"inkwolf"}],"actor_count":1,
    "story":{"slug":"salt","title":"Salt"},"chapter":{"code":"c1","position":2,"kind_number":2}}]}"""

private class SignedAs(private val state: SignInState) : SessionRepository {
    override val signInState: Flow<SignInState> = flowOf(SignInState.Checking, state)
    override suspend fun signOut(): DataResult<Unit> = DataResult.Success(Unit)
}

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = android.app.Application::class)
class PressedNotificationTest {
    private val phone = RuntimeEnvironment.getApplication()
    private val manager = phone.getSystemService(NotificationManager::class.java)
    private val database = FakeHomeDatabase(mutableMapOf("my_notifications" to NOTES, "mark_notifications_read" to "1"))

    @AfterTest
    fun putDown() {
        PressedNotifications.waiting.value = null
    }

    private suspend fun routeFor(noteId: String, isSeveral: Boolean = false, state: SignInState = SignInState.SignedIn) =
        routeForNotification(GhemotocBackend.forTesting(SignedAs(state), database), noteId, isSeveral, "en")

    @Test
    fun `a press opens the chapter and the note counts as read`() = runTest {
        assertEquals(AppRoute.Chapter("salt", "c1"), routeFor("n1"))
        assertEquals(listOf("my_notifications", "mark_notifications_read"), database.asked)
    }

    @Test
    fun `several notes, one that is gone and no connection all open the Inbox`() = runTest {
        assertEquals(AppRoute.Inbox, routeFor("n1", isSeveral = true))
        assertEquals(AppRoute.Inbox, routeFor("not-there"))
        database.problems["my_notifications"] = DataProblem.Offline
        assertEquals(AppRoute.Inbox, routeFor("n1"))
    }

    @Test
    fun `signed out, a press opens nothing and asks nothing`() = runTest {
        assertNull(routeFor("n1", state = SignInState.SignedOut))
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `the press is read from the intent, but not a second time from the recent apps`() {
        val pressed = Intent().putExtra(NOTE_ID, "n1").putExtra(NOTE_KIND, "several")
        PressedNotifications.readFrom(Intent(pressed).addFlags(Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY))
        PressedNotifications.readFrom(Intent())
        PressedNotifications.readFrom(null)
        assertNull(PressedNotifications.waiting.value)
        PressedNotifications.readFrom(pressed)
        assertEquals(PressedNotification("n1", isSeveral = true), PressedNotifications.waiting.value)
    }

    @Test
    fun `without all four settings there is no Firebase`() {
        assertNull(firebaseOptions("project", "app", "", "1"))
        assertEquals("project", assertNotNull(firebaseOptions("project", "app", "key", "1")).projectId)
    }

    @Test
    fun `Android 13 is asked first, and an older phone that hides them is not`() = runTest {
        val google = GooglePhoneAddress(phone, NotificationQuestion(), isReady = true)
        shadowOf(manager).setNotificationsEnabled(false)
        assertEquals(PhonePermission.NotAsked, google.permission())
        shadowOf(phone).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertEquals(PhonePermission.Refused, google.permission())
        shadowOf(manager).setNotificationsEnabled(true)
        assertEquals(PhonePermission.Allowed, google.permission())
    }

    @Test
    fun `nothing of Firebase starts with the app`() {
        val parts = phone.packageManager.getPackageInfo(
            phone.packageName,
            PackageManager.PackageInfoFlags.of((PackageManager.GET_PROVIDERS or PackageManager.GET_META_DATA).toLong()),
        )
        assertEquals(emptyList(), parts.providers.orEmpty().map { it.name }.filter { "FirebaseInitProvider" in it })
        val values = phone.packageManager.getApplicationInfo(phone.packageName, PackageManager.GET_META_DATA).metaData
        assertEquals(false, values.getBoolean("firebase_messaging_auto_init_enabled", true))
    }
}
