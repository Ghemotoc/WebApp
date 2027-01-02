/*
 * Says "I have the app open" for a member who chose "Show when I'm online", and answers who else is
 * online (S1-E16-98; the website's PresenceHeartbeat and useOnlineHandles, story S1-E13-01).
 * Who calls it: AccountClosingGate, which stands around every screen; Settings › Privacy, when the
 * choice changes; and a writer's page.
 * What it calls next: my_privacy_settings(), note_i_am_online() and who_is_online().
 *
 * With the choice off nothing is sent (GDPR art. 25(2)). The database holds every rule: it keeps
 * nothing for a member who didn't choose it, and it answers only about people who follow the member
 * and where neither blocks the other.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import tech.ghemotoc.core.database.NoteIAmOnlineRpc
import tech.ghemotoc.core.database.WhoIsOnlineRpc
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlin.time.TimeMark
import kotlin.time.TimeSource

/** How often the app says and asks it: a minute, as on the website, well inside the database's five. */
const val ONLINE_REFRESH_MILLIS: Long = 60_000L

/** Each page has its own gate, so a call this soon after the last one comes from a page just opened. */
private val tooSoon = 50.seconds

/** After this long without a call the app was away, and the choice may have changed on the website. */
private val away = 5.minutes

/** The member's own sign of life, and everybody else's. */
class OnlineStatusKeeper internal constructor(
    private val calls: DatabaseCalls,
    private val settings: MemberSettingsRepository,
    private val session: SessionRepository,
    private val clock: TimeSource = TimeSource.Monotonic,
    // One scope for the app's life: it must not depend on which screen is open.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val oneAtATime = Mutex()

    /** The member's choice, or null until it is read. */
    private var isChosen: Boolean? = null
    private var lastCall: TimeMark? = null

    init {
        // The next account on this phone has its own choice.
        scope.launch {
            session.signInState.collect { if (it == SignInState.SignedOut) oneAtATime.withLock { forget() } }
        }
    }

    /** The app is in front. Called on every page and once a minute while one stays in view. */
    fun appIsOpen() {
        scope.launch {
            // Step 1: a visitor has nothing to show.
            if (session.signInState.first { it != SignInState.Checking } != SignInState.SignedIn) return@launch
            oneAtATime.withLock {
                // Step 2: once a minute is enough, however many pages are opened.
                val sinceLast = lastCall?.elapsedNow()
                if (sinceLast != null && sinceLast < tooSoon) return@withLock
                if (sinceLast != null && sinceLast > away) isChosen = null
                lastCall = clock.markNow()
                // Step 3: only a member who chose it is shown. A choice that can't be read counts as no.
                if (isChosen == null) isChosen = (settings.privacy() as? DataResult.Success)?.value?.showsOnlineStatus
                if (isChosen == true) sayIt()
            }
        }
    }

    /** The member changed the choice in Settings and it is saved; on shows them at once. */
    fun choiceSaved(isOn: Boolean) {
        scope.launch {
            oneAtATime.withLock {
                isChosen = isOn
                if (isOn) {
                    lastCall = clock.markNow()
                    sayIt()
                }
            }
        }
    }

    /** True when [handle] shows as online to the member; false too when it can't be read. */
    suspend fun isOnline(handle: String): Boolean {
        val answer = calls.call(
            WhoIsOnlineRpc.NAME,
            WhoIsOnlineRpc.Args(listOf(handle)),
            WhoIsOnlineRpc.Args.serializer(),
            WhoIsOnlineRpc.result,
        )
        return (answer as? DataResult.Success)?.value.orEmpty().any { it.equals(handle, ignoreCase = true) }
    }

    private fun forget() {
        isChosen = null
        lastCall = null
    }

    /** A failure waits for the next minute: nothing on a page depends on it. */
    private suspend fun sayIt() {
        calls.call(NoteIAmOnlineRpc.NAME, null, NoteIAmOnlineRpc.result)
    }
}
