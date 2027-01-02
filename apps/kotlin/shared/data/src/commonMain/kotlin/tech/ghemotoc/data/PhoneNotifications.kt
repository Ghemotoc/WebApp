/*
 * Notifications on this phone for new chapters and finished stories (S1-E16-42; Robert's yes, 1 Jan 2027).
 * Who calls it: PhoneNotificationsGate, which stands around every screen; the pages where a member
 * follows something; Settings › Notifications; and every sign-out, through ForgetsPhoneOnSignOut.
 * What it calls next: the phone's own service (PhoneAddressSource), then the database functions
 * save_phone_address() and delete_phone_address().
 *
 * The rules (Vera and Nora, 1 Jan 2027):
 * - nothing starts and nothing is stored until the member turns it on, on this phone;
 * - the app asks once, after the member follows something, and a no is final until Settings;
 * - the phone's address goes at once when it is turned off here, turned off in the phone's own
 *   settings, or when the member signs out;
 * - the address is never logged and never shown.
 */
package tech.ghemotoc.data

import kotlin.time.Duration.Companion.hours
import kotlin.time.TimeSource
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withTimeoutOrNull
import tech.ghemotoc.core.database.DeletePhoneAddressRpc
import tech.ghemotoc.core.database.SavePhoneAddressRpc

/** The switch in feature_flags. Off until Privacy 1.6 is live. */
private const val PHONE_SWITCH = "phone_notifications"

/** Where the member's choice is kept, on this phone only. */
internal const val PHONE_CHOICE = "phone-notifications"

/** Signing out waits no longer than this for the address to go; without a live sign-in nothing is sent anyway. */
private const val SIGN_OUT_WAIT_MS = 5_000L

/** How long the app may be left and opened again before the switch and the address are looked at again. */
private val LOOK_AGAIN_AFTER = 1.hours

/** What the phone's own settings say about the app's notifications. */
enum class PhonePermission {
    /** They show. */
    Allowed,

    /** The phone hasn't asked, or doesn't say. */
    NotAsked,

    /** The phone hides them, and only its own settings can change that. */
    Refused,
}

/** What the phone's own service gives: Firebase on Android, Apple's on iPhone and iPad. */
interface PhoneAddressSource {
    /** "android" or "ios", as the database writes it. */
    val platform: String

    /** False in a build without the service's settings; then notifications are never offered. */
    val isReady: Boolean

    /** What the phone's settings say now. */
    suspend fun permission(): PhonePermission

    /** Lets the phone ask its own question, where it has one. True when notifications may show. */
    suspend fun askPermission(): Boolean

    /** Opens the app's page in the phone's settings. */
    fun openPhoneSettings()

    /** This phone's address, or null when the service can't be reached. The first call starts the service. */
    suspend fun address(): String?

    /** Deletes the address at the service and stops it. */
    suspend fun forget()
}

/** The stand-in until a frame gives its own. */
private object NoPhoneAddress : PhoneAddressSource {
    override val platform = ""
    override val isReady = false
    override suspend fun permission() = PhonePermission.Refused
    override suspend fun askPermission() = false
    override fun openPhoneSettings() = Unit
    override suspend fun address(): String? = null
    override suspend fun forget() = Unit
}

/** What the member chose on this phone. No value: nobody asked yet. */
internal enum class PhoneChoice {
    /** Turned on. */
    On,

    /** Said no, or turned it off. */
    No,

    /** Turned off, but the database couldn't be told yet; the next visit tries again. */
    Leaving,
}

/**
 * What the screens show.
 *
 * @property isOffered false while the switch is off, for a visitor, or in a build without the service.
 * @property isOn the member turned it on here.
 * @property isBlocked the phone's own settings hide the app's notifications, so the switch can't work.
 * @property isAsking the question after a follow is open.
 * @property hasFailed turning it on didn't work.
 */
data class PhoneNotificationState(
    val isOffered: Boolean = false,
    val isOn: Boolean = false,
    val isBlocked: Boolean = false,
    val isAsking: Boolean = false,
    val hasFailed: Boolean = false,
)

/** Keeps the phone's address in step with what the member wants. */
class PhoneNotifications internal constructor(
    private val calls: DatabaseCalls,
    private val tables: TableReads,
    private val session: SessionRepository,
    private val store: DeviceStore,
    // One scope for the app's life: it must not depend on which screen is open.
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private var source: PhoneAddressSource = NoPhoneAddress
    private var isFollowing = false
    private var lastLook = TimeSource.Monotonic.markNow()

    /** True once the address is gone in this visit, so a phone that blocks the app is told once. */
    private var isAddressGone = false

    /** The address the database has from this visit; the service announces it a second time. */
    private var savedAddress: String? = null

    /** One step at a time, so turning off never overtakes turning on. */
    private val oneAtATime = Mutex()
    private val current = MutableStateFlow(PhoneNotificationState())

    /** What the screens show. */
    val state: StateFlow<PhoneNotificationState> = current.asStateFlow()

    /** The frame gives the phone's service, once, before the first screen. */
    fun connect(phone: PhoneAddressSource) {
        source = phone
    }

    /** Starts following the sign-in state; a second call changes nothing. */
    fun start() {
        if (isFollowing || !source.isReady) return
        isFollowing = true
        scope.launch {
            session.signInState.distinctUntilChanged().collect { signIn ->
                when (signIn) {
                    SignInState.Checking -> Unit
                    SignInState.SignedIn -> oneAtATime.withLock { look() }
                    // Also when the sign-in ended somewhere else: the address at the service goes.
                    SignInState.SignedOut -> oneAtATime.withLock { leavePhone() }
                }
            }
        }
    }

    /**
     * The app came to the front. The phone's own settings may have changed in the meantime; the rest is
     * only looked at again after a while, so moving between two apps asks the database nothing.
     */
    fun appShown() {
        if (!current.value.isOffered) return
        scope.launch {
            oneAtATime.withLock {
                val isSame = isBlocked(source.permission()) == current.value.isBlocked
                if (!isSame || lastLook.elapsedNow() > LOOK_AGAIN_AFTER) look()
            }
        }
    }

    /**
     * The service gave this phone another [address]. Nothing happens unless the member turned it on; while
     * the app is closed the next visit sends it.
     */
    fun addressChanged(address: String) {
        if (!isFollowing) return
        scope.launch { oneAtATime.withLock { if (address != savedAddress) look() } }
    }

    /** The member followed something: ask, but only the first time, and never what the phone already refuses. */
    fun followed() {
        val canAsk = current.value.isOffered && !current.value.isBlocked && choice() == null
        if (canAsk) current.update { it.copy(isAsking = true) }
    }

    /** "Not now": the app doesn't ask again. */
    fun saidNo() {
        keep(PhoneChoice.No)
        current.update { it.copy(isAsking = false, isOn = false) }
    }

    /** The member said yes. The phone asks its own question first, and its no counts as the member's. */
    fun turnOn() {
        current.update { it.copy(isAsking = false, hasFailed = false) }
        scope.launch {
            // Refused in the phone's settings, the phone asks nothing any more. The yes is kept and the settings open;
            // back in the app, appShown() sees whether they were changed.
            if (source.permission() == PhonePermission.Refused) {
                keep(PhoneChoice.On)
                current.update { it.copy(isOn = true, isBlocked = true) }
                source.openPhoneSettings()
                return@launch
            }
            val isAllowed = source.askPermission()
            keep(if (isAllowed) PhoneChoice.On else PhoneChoice.No)
            current.update { it.copy(isOn = isAllowed, isBlocked = !isAllowed) }
            if (isAllowed) oneAtATime.withLock { look() }
        }
    }

    /** Opens the app's page in the phone's settings. */
    fun openPhoneSettings() = source.openPhoneSettings()

    /** Turns it off and lets the address go. */
    fun turnOff() {
        keep(PhoneChoice.Leaving)
        current.update { it.copy(isOn = false, hasFailed = false) }
        scope.launch { oneAtATime.withLock { leaveAccount() } }
    }

    /** Before signing out, while the database still knows who asks. */
    internal suspend fun beforeSignOut() {
        if (choice() != PhoneChoice.On && choice() != PhoneChoice.Leaving) return
        withTimeoutOrNull(SIGN_OUT_WAIT_MS) { oneAtATime.withLock { deleteAddress() } }
    }

    // ---- Steps, one at a time ----

    /** Reads the switch and the phone's settings, and does what the member's choice asks for. */
    private suspend fun look() {
        val isOffered = isSwitchOn() ?: return
        val permission = source.permission()
        lastLook = TimeSource.Monotonic.markNow()
        current.update { it.copy(isOffered = isOffered, isBlocked = isBlocked(permission), isOn = choice() == PhoneChoice.On) }
        when {
            choice() == PhoneChoice.Leaving -> leaveAccount()
            choice() != PhoneChoice.On || !isOffered -> Unit
            permission == PhonePermission.Allowed -> saveAddress()
            // Turned off in the phone's own settings: nobody tells us, so the app looks (Vera, part 10).
            else -> if (!isAddressGone) deleteAddress()
        }
    }

    /** Turned on here and not allowed there, or refused by the phone outright. */
    private fun isBlocked(permission: PhonePermission): Boolean =
        permission == PhonePermission.Refused || (choice() == PhoneChoice.On && permission != PhonePermission.Allowed)

    /** Sends the address. It goes at each visit, because the database forgets a phone after 90 days. */
    private suspend fun saveAddress() {
        val address = source.address() ?: return
        // The member may have turned it off while the service answered.
        if (choice() != PhoneChoice.On) return
        isAddressGone = false
        val args = SavePhoneAddressRpc.Args(phoneAddress = address, phonePlatform = source.platform)
        val answer = calls.call(SavePhoneAddressRpc.NAME, args, SavePhoneAddressRpc.Args.serializer(), SavePhoneAddressRpc.result)
        if (answer == DataResult.Success(true)) savedAddress = address
        // False: this account gets no notifications, so nothing may stay at the service either.
        if (answer == DataResult.Success(false)) {
            source.forget()
            store.remove(PHONE_CHOICE)
            current.update { it.copy(isOn = false, hasFailed = true) }
        }
    }

    /** Tells the database and the service, and remembers the no once the database knows. */
    private suspend fun leaveAccount() {
        if (deleteAddress() && choice() == PhoneChoice.Leaving) keep(PhoneChoice.No)
    }

    /** True when the database forgot this phone. */
    private suspend fun deleteAddress(): Boolean {
        // Without an address the database takes the phone of this sign-in.
        val answer = calls.call(
            DeletePhoneAddressRpc.NAME,
            DeletePhoneAddressRpc.Args(),
            DeletePhoneAddressRpc.Args.serializer(),
            DeletePhoneAddressRpc.result,
        )
        source.forget()
        savedAddress = null
        isAddressGone = answer is DataResult.Success
        return isAddressGone
    }

    /** Nobody is signed in: the yes belonged to that member, a no stays. */
    private suspend fun leavePhone() {
        if (choice() == PhoneChoice.On || choice() == PhoneChoice.Leaving) {
            store.remove(PHONE_CHOICE)
            source.forget()
        }
        current.value = PhoneNotificationState()
    }

    /** Null when it couldn't be read; then nothing changes until the next visit. */
    private suspend fun isSwitchOn(): Boolean? =
        when (val flags = tables.rows("feature_flags", "key,is_enabled", FlagRow.serializer())) {
            is DataResult.Success -> flags.value.isOn(PHONE_SWITCH, otherwise = false)
            is DataResult.Failure -> null
        }

    private fun choice(): PhoneChoice? = store.read(PHONE_CHOICE)?.let { kept -> PhoneChoice.entries.find { it.name == kept } }

    private fun keep(choice: PhoneChoice) = store.write(PHONE_CHOICE, choice.name)
}

/** The app's sign-in state, with the phone's address let go before every sign-out. */
internal class ForgetsPhoneOnSignOut(
    private val session: SessionRepository,
    private val phone: PhoneNotifications,
) : SessionRepository by session {
    override suspend fun signOut(): DataResult<Unit> {
        phone.beforeSignOut()
        return session.signOut()
    }
}
