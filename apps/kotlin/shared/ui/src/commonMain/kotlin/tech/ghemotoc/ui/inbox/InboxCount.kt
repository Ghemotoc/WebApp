/*
 * How many new things wait in the Inbox (APPS-HUB-4; the website's useUnreadMessageCount.ts,
 * useUnreadNotificationCount.ts and countBadgeText.ts).
 * Who calls it: HomeScreen, through InboxCountViewModel.
 * What it calls next: unread_message_count() and my_unread_notification_count(), which count only
 * the caller's own chats and notes.
 */
package tech.ghemotoc.ui.inbox

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.MyUnreadNotificationCountRpc
import tech.ghemotoc.core.database.UnreadMessageCountRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState

/** The biggest number the badge spells out (Robert's "Small number, 9+ cap", 24 Nov 2026). */
const val BADGE_COUNT_CAP = 9

/** The words on the badge: null for nothing new, the number up to 9, then "9+". */
fun badgeText(count: Int): String? = when {
    count < 1 -> null
    count > BADGE_COUNT_CAP -> "$BADGE_COUNT_CAP+"
    else -> count.toString()
}

/** Reads the count. */
class InboxCountRepository(private val calls: DatabaseCalls) {
    /** Chats with an unread message and unread notes together, or the first problem. */
    suspend fun unread(): DataResult<Int> = coroutineScope {
        val chats = async { calls.call(UnreadMessageCountRpc.NAME, null, UnreadMessageCountRpc.result) }
        val notes = async { calls.call(MyUnreadNotificationCountRpc.NAME, null, MyUnreadNotificationCountRpc.result) }
        val chatsAnswer = chats.await()
        val notesAnswer = notes.await()
        when {
            chatsAnswer is DataResult.Failure -> chatsAnswer
            notesAnswer is DataResult.Failure -> notesAnswer
            else -> {
                val total = (chatsAnswer as DataResult.Success).value + (notesAnswer as DataResult.Success).value
                DataResult.Success(total.toInt())
            }
        }
    }
}

/**
 * Keeps the count for whoever is signed in.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param signInState from SessionRepository.
 * @param repository reads the count.
 */
class InboxCountLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: InboxCountRepository,
) {
    private val currentCount = MutableStateFlow<Int?>(null)
    private var running: Job? = null

    /** The count, or null for a visitor, who has no Inbox. */
    val count: StateFlow<Int?> = currentCount.asStateFlow()

    init {
        scope.launch {
            signInState.distinctUntilChanged().collect { signIn ->
                // Another account must never see the last one's number.
                running?.cancel()
                running = null
                currentCount.value = if (signIn == SignInState.SignedIn) 0 else null
                refresh()
            }
        }
    }

    /** Counts again. A count that can't be read leaves the number as it was: it is only a hint. */
    fun refresh() {
        if (currentCount.value == null || running?.isActive == true) return
        running = scope.launch {
            val answer = repository.unread()
            if (answer is DataResult.Success) currentCount.value = answer.value
        }
    }
}

/** Keeps the count while the phone turns. */
class InboxCountViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The count. */
    val inbox = InboxCountLoader(viewModelScope, backend.session.signInState, InboxCountRepository(backend.calls))
}
