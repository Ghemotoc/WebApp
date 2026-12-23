/*
 * Holds the reading settings every screen shares: a change in the reader's Aa sheet shows in
 * Settings › Reading at once, and the other way round (APPS-RS-1; story S1-E4-02, board J34).
 * Who calls it: the reader and Settings › Reading, through GhemotocBackend.readingSettings:
 *   val reading by backend.readingSettings.state.collectAsStateWithLifecycle()
 *   backend.readingSettings.change { it.copy(paper = ReadingPaper.SEPIA) }
 * What it calls next: ReadingSettingsRepository for a member, DeviceStore for a visitor.
 *
 * The one rule to keep: nothing is saved to an account before that account's settings were read,
 * because the database saves the whole set and a blind save would wipe the member's choices.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.serialization.SerializationException
import kotlin.time.Duration.Companion.milliseconds

/** One change to the settings, such as { it.copy(textSize = 20) }. */
typealias ReadingSettingsChange = (ReadingSettings) -> ReadingSettings

/** How long the reader must leave the controls alone before a save, so a slider saves once. */
private val quietTime = 600.milliseconds

/** Where a visitor's settings are kept on the device. */
private const val DEVICE_KEY = "ghemotoc.reading_settings"

/**
 * The settings now.
 *
 * @property saved what the account or the device holds, or null until it is read.
 * @property waiting changes not saved yet, oldest first.
 * @property couldNotLoad the account's settings couldn't be read; the defaults show meanwhile.
 * @property couldNotSave the last save failed; the changes stay on screen and go with the next one.
 */
data class ReadingSettingsState(
    internal val saved: ReadingSettings? = null,
    internal val waiting: List<ReadingSettingsChange> = emptyList(),
    val couldNotLoad: Boolean = false,
    val couldNotSave: Boolean = false,
) {
    /** What to draw: the saved set with every waiting change on top. */
    val settings: ReadingSettings = waiting.fold(saved ?: ReadingSettings()) { set, change -> change(set) }

    /** False while the saved set is still being read; the reader may hold its first drawing for it. */
    val isLoaded: Boolean get() = saved != null
}

/** Where one visit's settings live: a member's account or a visitor's device. */
private class SettingsPlace(
    val read: suspend () -> DataResult<ReadingSettings>,
    val save: suspend (ReadingSettings) -> DataResult<Unit>,
)

/** Reads, shares and saves the reading settings for as long as the app runs. */
class ReadingSettingsKeeper internal constructor(
    private val repository: ReadingSettingsRepository,
    private val device: DeviceStore,
    session: SessionRepository,
    // One scope for the app's life: a save must not stop because its screen closed.
    scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val current = MutableStateFlow(ReadingSettingsState())

    /** Says "there is something to read or save"; several in a row count as one. */
    private val work = Channel<Unit>(Channel.CONFLATED)

    /** The settings now and every change after. */
    val state: StateFlow<ReadingSettingsState> = current.asStateFlow()

    init {
        scope.launch {
            // Signing in or out stops the old visit's work before the new one starts.
            session.signInState.distinctUntilChanged().collectLatest { signIn ->
                when (signIn) {
                    SignInState.Checking -> Unit
                    SignInState.SignedIn -> visit(accountPlace())
                    SignInState.SignedOut -> visit(devicePlace())
                }
            }
        }
    }

    /** Applies [change] on screen at once and saves it when the reader pauses. */
    fun change(change: ReadingSettingsChange) {
        current.update { it.copy(waiting = it.waiting + change) }
        work.trySend(Unit)
    }

    /** Reads or saves again after couldNotLoad or couldNotSave, for a Try again button. */
    fun tryAgain() {
        work.trySend(Unit)
    }

    /** Everything one signed-in or signed-out stretch does, until the sign-in state changes. */
    private suspend fun visit(place: SettingsPlace) {
        // Step 1: forget the last person's settings, so they never show or save for the next one.
        current.value = ReadingSettingsState()
        load(place)
        // Step 2: save after each pause. One save at a time, so an older one never lands last.
        while (true) {
            work.receive()
            waitForAPause()
            if (load(place)) save(place)
        }
    }

    /** Returns once nothing has changed for [quietTime]. */
    private suspend fun waitForAPause() {
        var isStillChanging = true
        while (isStillChanging) {
            isStillChanging = withTimeoutOrNull(quietTime) { work.receive() } != null
        }
    }

    /** Reads the saved set unless it is here already. Returns whether it is. */
    private suspend fun load(place: SettingsPlace): Boolean {
        if (current.value.isLoaded) return true
        val answer = place.read()
        current.update {
            when (answer) {
                is DataResult.Success -> it.copy(saved = answer.value, couldNotLoad = false)
                is DataResult.Failure -> it.copy(couldNotLoad = true, couldNotSave = it.waiting.isNotEmpty())
            }
        }
        return current.value.isLoaded
    }

    /** Saves the whole set when something waits. */
    private suspend fun save(place: SettingsPlace) {
        val sent = current.value
        if (sent.waiting.isEmpty()) return
        val answer = place.save(sent.settings)
        current.update {
            when (answer) {
                // Changes made while this save was on its way stay in the list for the next one.
                is DataResult.Success -> it.copy(
                    saved = sent.settings,
                    waiting = it.waiting.drop(sent.waiting.size),
                    couldNotSave = false,
                )
                is DataResult.Failure -> it.copy(couldNotSave = true)
            }
        }
    }

    private fun accountPlace() = SettingsPlace(read = repository::mine, save = repository::save)

    private fun devicePlace() = SettingsPlace(
        read = { DataResult.Success(readFromDevice()) },
        save = { settings ->
            device.write(DEVICE_KEY, DataJson.encodeToString(StoredReadingSettings.serializer(), settings.toStored()))
            DataResult.Success(Unit)
        },
    )

    /** The visitor's settings; the defaults when there are none or the copy is broken. */
    private fun readFromDevice(): ReadingSettings {
        val text = device.read(DEVICE_KEY) ?: return ReadingSettings()
        return try {
            DataJson.decodeFromString(StoredReadingSettings.serializer(), text).toSettings()
        } catch (_: SerializationException) {
            // A copy from another version: start from the defaults; the next change replaces it.
            ReadingSettings()
        }
    }
}
