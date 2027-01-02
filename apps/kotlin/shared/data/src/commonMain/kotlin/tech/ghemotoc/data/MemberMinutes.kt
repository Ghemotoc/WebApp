/*
 * Notes that a member used the app today, and counts their minutes in it (S1-E16-95; the website's
 * useActiveMinutes.ts, story S1-E15-04). The day also keeps the account from counting as unused.
 * Who calls it: NoteBeingHere, which stands on every screen, and the chapter editor for each
 * change of the text, both through GhemotocBackend.memberMinutes.
 * What it calls next: the database function note_active_minute().
 *
 * Only "here", and whether a chapter is open, is sent, never which page. A visitor sends nothing.
 */
package tech.ghemotoc.data

import kotlin.time.ComparableTimeMark
import kotlin.time.Duration
import kotlin.time.Duration.Companion.minutes
import kotlin.time.TimeSource
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.NoteActiveMinuteRpc

/** How often a minute is counted. */
private val EVERY = 1.minutes

/** How long after the last touch somebody still counts as being there, as on the website. */
private val STILL_HERE = 2.minutes

/** A screen in view. @property isReading it shows a chapter. Two screens are never equal: each is its own. */
class ScreenInView(val isReading: Boolean)

/** One counter for the whole app, whichever screens are open. */
class MemberMinutes internal constructor(
    private val calls: DatabaseCalls,
    private val session: SessionRepository,
    private val clock: TimeSource.WithComparableMarks = TimeSource.Monotonic,
    // One scope for the app's life: it must not depend on which screen is open.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val screens = MutableStateFlow<List<ScreenInView>>(emptyList())
    private val lastTouch = MutableStateFlow(clock.markNow())
    private var lastSent: ComparableTimeMark? = null
    private var isFollowing = false

    /** Starts counting; a second call changes nothing. */
    fun start() {
        if (isFollowing) return
        isFollowing = true
        scope.launch {
            combine(session.signInState, screens) { signIn, open -> signIn to open.isNotEmpty() }
                .distinctUntilChanged()
                .collectLatest { (signIn, isInView) ->
                    // The next member on this phone starts with a minute of their own.
                    if (signIn == SignInState.SignedOut) lastSent = null
                    if (signIn == SignInState.SignedIn && isInView) count()
                }
        }
    }

    /** [screen] came into view: opening the app, or coming back to it, counts as being there. */
    fun enter(screen: ScreenInView) {
        touched()
        screens.update { it + screen }
    }

    /** [screen] left, or the app went to the background. */
    fun leave(screen: ScreenInView) = screens.update { it - screen }

    /** The member touched, scrolled or typed. */
    fun touched() {
        lastTouch.value = clock.markNow()
    }

    /** Sends the first minute at once, or once a minute has passed since the last, then one each minute. */
    private suspend fun count() {
        delay(lastSent?.let { EVERY - it.elapsedNow() } ?: Duration.ZERO)
        while (true) {
            if (lastTouch.value.elapsedNow() <= STILL_HERE) send()
            delay(EVERY)
        }
    }

    /**
     * Sends one minute, on its own: going from one screen to the next must not stop it on its way.
     * One that doesn't arrive is lost; that is no reason to trouble anyone.
     */
    private fun send() {
        lastSent = clock.markNow()
        val args = NoteActiveMinuteRpc.Args(isReading = screens.value.lastOrNull()?.isReading == true)
        scope.launch {
            calls.call(NoteActiveMinuteRpc.NAME, args, NoteActiveMinuteRpc.Args.serializer(), NoteActiveMinuteRpc.result)
        }
    }
}
