/*
 * What happens on Settings › Change email, without any drawing (S1-E16-22; story S1-E2-05).
 * Who calls it: ChangeEmailViewModel, and ChangeEmailScreen through it.
 * What it calls next: LoginSettingsRepository.
 *
 * The current address and the new one each get a six-digit code, and the address changes once both
 * are typed (Robert, 25 Oct 2026, 09:15), so a phone left unlocked can't move the account to
 * someone else's inbox.
 */
package tech.ghemotoc.ui.settings

import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.EmailChangeResult
import tech.ghemotoc.data.EmailCodeResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.signin.CODE_LENGTH
import tech.ghemotoc.ui.signin.waitBetweenEmails

/** The step the page shows. */
enum class ChangeEmailStep { NewAddress, CurrentCode, NewCode }

/** What the page has to say; ChangeEmailScreen holds the words. */
enum class ChangeEmailMessage {
    AddressMissing,
    SameAddress,
    InvalidAddress,
    AddressInUse,
    TooManyTries,
    CouldNotSend,
    CodeMissing,
    WrongCode,
    CouldNotCheck,
}

/**
 * What was typed and what is happening.
 *
 * @property newAddress the address being typed, then the one that waits for its codes.
 * @property canSendAgainAt when new codes can be sent, or null when they can be now.
 * @property isDone true once the address has changed.
 */
data class ChangeEmailState(
    val step: ChangeEmailStep = ChangeEmailStep.NewAddress,
    val currentAddress: String = "",
    val newAddress: String = "",
    val code: String = "",
    val message: ChangeEmailMessage? = null,
    val messageRound: Int = 0,
    val isBusy: Boolean = false,
    val canSendAgainAt: Instant? = null,
    val isDone: Boolean = false,
) {
    // Written by hand so a crash report or log can never hold an address or a code (rule 12).
    override fun toString(): String = "ChangeEmailState(step=$step, message=$message, isBusy=$isBusy)"
}

/** Runs the page. @param now the time, from the phone's clock. */
class ChangeEmailModel(
    private val scope: CoroutineScope,
    private val backend: GhemotocBackend,
    private val now: () -> Instant,
) {
    private val login = backend.loginSettings
    private val current = MutableStateFlow(ChangeEmailState())

    /** Reads the address now, and a change that waits for its codes from before. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { readAddresses() }

    /** What was typed and what is happening. */
    val state: StateFlow<ChangeEmailState> = current.asStateFlow()

    /** The address field changed. */
    fun changeAddress(address: String) = current.update { it.copy(newAddress = address, message = null) }

    /** The code field changed: digits only. */
    fun changeCode(typed: String) {
        val code = typed.filter { it in '0'..'9' }.take(CODE_LENGTH)
        current.update { it.copy(code = code, message = null) }
    }

    /** Sends the two codes; also for sending new ones, which replace the old. */
    fun sendCodes() {
        val before = current.value
        if (before.newAddress.isBlank()) return say(ChangeEmailMessage.AddressMissing)
        val waitsUntil = before.canSendAgainAt
        if (before.step != ChangeEmailStep.NewAddress && waitsUntil != null && now() < waitsUntil) return
        whileBusy {
            when (login.changeEmail(before.currentAddress, before.newAddress)) {
                EmailChangeResult.CodesSent -> {
                    current.update { it.copy(newAddress = it.newAddress.trim(), canSendAgainAt = now() + waitBetweenEmails) }
                    goTo(ChangeEmailStep.CurrentCode)
                }
                EmailChangeResult.SameAddress -> say(ChangeEmailMessage.SameAddress)
                EmailChangeResult.InvalidAddress -> say(ChangeEmailMessage.InvalidAddress)
                EmailChangeResult.AddressInUse -> say(ChangeEmailMessage.AddressInUse)
                EmailChangeResult.TooManyTries -> say(ChangeEmailMessage.TooManyTries)
                is EmailChangeResult.Failed -> say(ChangeEmailMessage.CouldNotSend)
            }
        }
    }

    /** Checks the code of the step on screen, then goes on to the next. */
    fun submitCode() {
        val before = current.value
        if (before.code.length < CODE_LENGTH) return say(ChangeEmailMessage.CodeMissing)
        val isFirst = before.step == ChangeEmailStep.CurrentCode
        val address = (if (isFirst) before.currentAddress else before.newAddress).trim().lowercase()
        whileBusy {
            when (login.confirmEmail(address, before.code)) {
                EmailCodeResult.Right ->
                    if (isFirst) goTo(ChangeEmailStep.NewCode) else current.update { it.copy(code = "", isDone = true) }
                EmailCodeResult.Wrong -> say(ChangeEmailMessage.WrongCode)
                EmailCodeResult.TooManyTries -> say(ChangeEmailMessage.TooManyTries)
                EmailCodeResult.Failed -> say(ChangeEmailMessage.CouldNotCheck)
            }
        }
    }

    /** Back to the address, to type another one. */
    fun typeAnotherAddress() = goTo(ChangeEmailStep.NewAddress)

    private suspend fun readAddresses(): DataResult<Unit> = login.emails().map { emails ->
        val waiting = emails.pending
        current.update { it.copy(currentAddress = emails.current.orEmpty(), newAddress = waiting ?: it.newAddress) }
        // Codes asked for before the app closed still work, so the page goes on from there.
        if (waiting != null && current.value.step == ChangeEmailStep.NewAddress) goTo(ChangeEmailStep.CurrentCode)
    }

    private fun goTo(step: ChangeEmailStep) = current.update { it.copy(step = step, code = "", message = null) }

    private fun say(message: ChangeEmailMessage) =
        current.update { it.copy(message = message, messageRound = it.messageRound + 1) }

    /** Runs [work] with the buttons resting; a press meanwhile does nothing. */
    private fun whileBusy(work: suspend () -> Unit) {
        if (current.value.isBusy) return
        current.update { it.copy(isBusy = true, message = null) }
        scope.launch {
            try {
                work()
            } finally {
                current.update { it.copy(isBusy = false) }
            }
        }
    }
}
