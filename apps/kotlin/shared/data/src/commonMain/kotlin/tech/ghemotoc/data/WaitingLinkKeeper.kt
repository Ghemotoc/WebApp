/*
 * Remembers on this phone that a link to confirm an email address is on its way (S1-E16-66), so
 * Write can say so instead of asking the person to join a second time.
 * Who calls it: JoinFlow, when the link was sent; Write for a visitor, through
 * GhemotocBackend.waitingLink; GhemotocBackend.connect(), which starts it.
 * What it calls next: the store that no backup copies (NeverBackedUpStore.kt), and SignUpRepository.
 *
 * The rules are PRIVACY's (Vera, 1 Jan 2027; ePrivacy Directive, art. 5(3)): only the address and
 * the day of the first link are kept. Both go at the first log-in with any account, at "Use another
 * email" and 30 days after the first link. Never log the address or put it in an error.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlin.time.Clock
import kotlin.time.Duration.Companion.days
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Instant

/** The name the address and its day are kept under. */
private const val STORED_UNDER = "waiting-link"

/** How long an account waits for its email to be confirmed before it is deleted. */
private const val DAYS_KEPT = 30

/** How long the service waits before it sends the same address another email. */
private val waitBetweenLinks = 1.minutes

/**
 * A link on its way.
 *
 * @property hiddenAddress the address as a screen may show it, such as "l•••@example.com".
 * @property canSendAgainAt when another link can be asked for, or null for now.
 */
data class WaitingLink(val hiddenAddress: String, val canSendAgainAt: Instant? = null)

/** How "Send the link again" ended. */
enum class LinkAgainResult {
    /** The service answered. Whatever it said, the person reads the same words (Vera, 1 Jan 2027). */
    Answered,

    /** The phone has no connection, which says nothing about the account. */
    Offline,
}

/** What is kept: the [address], and the [firstDay] a link went to it, in days since 1970. */
private data class KeptAddress(val firstDay: Long, val address: String)

/** Keeps one waiting address. */
class WaitingLinkKeeper internal constructor(
    private val store: DeviceStore,
    private val session: SessionRepository,
    private val signUp: SignUpRepository,
    private val now: () -> Instant = { Clock.System.now() },
    // One scope for the app's life: it must not depend on which screen is open.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val current = MutableStateFlow<WaitingLink?>(null)

    /** The link that is on its way, or null. */
    val link: StateFlow<WaitingLink?> = current.asStateFlow()

    /** Reads what was kept, before any page shows, and forgets it at the first log-in. */
    internal fun start() {
        refresh()
        scope.launch {
            // Any account counts, and so does one that is logged in already when the app opens.
            session.signInState.collect { if (it == SignInState.SignedIn) forget() }
        }
    }

    /** Looks again whether the 30 days are over; Write calls it each time it opens. */
    fun refresh() {
        val kept = readKept()
        if (kept == null) return forget()
        val shown = hidden(kept.address)
        if (current.value?.hiddenAddress != shown) current.value = WaitingLink(shown)
    }

    /** A link went to [address]. The same address keeps its first day, so the 30 days never start again. */
    fun linkSent(address: String) {
        val trimmed = address.trim()
        val before = readKept()?.takeIf { it.address.equals(trimmed, ignoreCase = true) }
        store.write(STORED_UNDER, "${before?.firstDay ?: today()} $trimmed")
        current.value = WaitingLink(hidden(trimmed), canSendAgainAt = now() + waitBetweenLinks)
    }

    /** Forgets the address, here and on the phone. */
    fun forget() {
        store.remove(STORED_UNDER)
        current.value = null
    }

    /** "Send the link again", to the address that is kept. */
    suspend fun sendAgain(): LinkAgainResult {
        val address = readKept()?.address ?: return LinkAgainResult.Answered.also { forget() }
        val answer = signUp.resendConfirmation(address)
        if (answer == SendEmailResult.Failed(DataProblem.Offline)) return LinkAgainResult.Offline
        // A refusal or a limit can mean that the account exists, so it ends like a sent link. The
        // person may have logged in or chosen another email meanwhile; then there is nothing to update.
        current.update { it?.copy(canSendAgainAt = now() + waitBetweenLinks) }
        return LinkAgainResult.Answered
    }

    /** What the phone keeps, or null when there is nothing, it can't be read or its 30 days are over. */
    private fun readKept(): KeptAddress? {
        val text = store.read(STORED_UNDER) ?: return null
        val firstDay = text.substringBefore(' ').toLongOrNull() ?: return null
        val address = text.substringAfter(' ', missingDelimiterValue = "")
        // A first day after today means the phone's clock was changed: then the age isn't known.
        val isInTime = today() - firstDay in 0 until DAYS_KEPT
        return KeptAddress(firstDay, address).takeIf { isInTime && address.isNotEmpty() }
    }

    private fun today(): Long = now().epochSeconds / 1.days.inWholeSeconds
}

/** [address] with only its first letter and the part after the @, for a phone a family shares. */
internal fun hidden(address: String): String {
    val name = address.substringBeforeLast('@')
    return "${name.take(1)}•••@${address.substringAfterLast('@')}"
}
