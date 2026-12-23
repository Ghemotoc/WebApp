/*
 * What happens on Settings › Delete account, without any drawing (APPS-ME-2; story S1-E13-03,
 * boards J16, J17 and J17b).
 * Who calls it: DeleteAccountViewModel, and DeleteAccountScreen through it.
 * What it calls next: AccountDeletionKeeper to close the account, SignInRepository to log in again
 * and MyProfileRepository for the username to type.
 *
 * Two steps, as on the website: log in again when the last log-in is some time ago, so nobody can
 * delete an account from a phone left unlocked; then type the username.
 */
package tech.ghemotoc.ui.settings

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.AccountDeletion
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SIGN_IN_AGAIN_HINT
import tech.ghemotoc.data.SendEmailResult
import tech.ghemotoc.data.SignInResult
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.signin.CODE_LENGTH
import tech.ghemotoc.ui.signin.codeLifetime
import tech.ghemotoc.ui.signin.waitBetweenEmails
import kotlin.time.Instant

/** The step the page shows. */
enum class DeleteAccountStep { Password, Code, Username }

/** What the page has to say; DeleteAccountScreen holds the words. */
enum class DeleteAccountMessage {
    PasswordMissing,
    WrongPassword,
    CodeMissing,
    WrongCode,
    ExpiredCode,
    TooManyTries,
    CouldNotLogIn,
    LogInAgain,
    UsernameMissing,
    WrongUsername,
    CouldNotDelete,
}

/**
 * What the page is about.
 * @property handle null only for an account that never picked a username: nothing is typed then.
 */
data class DeleteAccountFacts(val handle: String?, val deletionDays: Int)

/**
 * What was typed and what is happening.
 *
 * @property messageRound goes up with each message, so the focus moves again for the same one.
 * @property canSendAgainAt when another email can be sent, or null when it can be now.
 * @property isDone true once the account is closed: the page can close.
 */
data class DeleteAccountState(
    val step: DeleteAccountStep = DeleteAccountStep.Password,
    val password: String = "",
    val code: String = "",
    val username: String = "",
    val message: DeleteAccountMessage? = null,
    val messageRound: Int = 0,
    val isBusy: Boolean = false,
    val canSendAgainAt: Instant? = null,
    val isDone: Boolean = false,
) {
    // Written by hand so a crash report or log can never hold a password, code or name (rule 12).
    override fun toString(): String = "DeleteAccountState(step=$step, message=$message, isBusy=$isBusy)"
}

/** Runs the page. @param now the time, from the phone's clock. */
class DeleteAccountModel(
    private val scope: CoroutineScope,
    private val backend: GhemotocBackend,
    private val now: () -> Instant,
) {
    private val current = MutableStateFlow(DeleteAccountState())
    private var codeSentAt: Instant? = null

    /** Reads the username and the days. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { readFacts() }

    /** What was typed and what is happening. */
    val state: StateFlow<DeleteAccountState> = current.asStateFlow()

    /** The password field changed. */
    fun changePassword(password: String) = current.update { it.copy(password = password, message = null) }

    /** The code field changed: digits only. */
    fun changeCode(typed: String) {
        val code = typed.filter { it in '0'..'9' }.take(CODE_LENGTH)
        current.update { it.copy(code = code, message = null) }
    }

    /** The username field changed. */
    fun changeUsername(username: String) = current.update { it.copy(username = username, message = null) }

    /** Log in again with the password. */
    fun submitPassword() {
        val answers = current.value
        if (answers.password.isEmpty()) return say(DeleteAccountMessage.PasswordMissing)
        whileBusy {
            showLogIn(backend.signIn.confirmWithPassword(answers.password), DeleteAccountMessage.WrongPassword)
        }
    }

    /** "Email me a code", for an account without a password; and sending it again. */
    fun sendCode() {
        val waitsUntil = current.value.canSendAgainAt
        if (waitsUntil != null && now() < waitsUntil) return
        whileBusy {
            when (backend.signIn.sendConfirmingCode()) {
                SendEmailResult.Sent -> showCodeStep()
                SendEmailResult.TooManyTries -> say(DeleteAccountMessage.TooManyTries)
                is SendEmailResult.Failed -> say(DeleteAccountMessage.CouldNotLogIn)
            }
        }
    }

    /** Log in again with the emailed code. */
    fun submitCode() {
        val answers = current.value
        if (answers.code.length < CODE_LENGTH) return say(DeleteAccountMessage.CodeMissing)
        val sentAt = codeSentAt
        val isExpired = sentAt != null && now() - sentAt >= codeLifetime
        whileBusy {
            showLogIn(backend.signIn.confirmWithCode(answers.code, isExpired), DeleteAccountMessage.WrongCode)
        }
    }

    /** Closes the account once the username is typed exactly; spaces around it don't count. */
    fun delete() {
        val handle = loader.content?.handle.orEmpty()
        val typed = current.value.username.trim()
        when {
            loader.content == null -> return
            handle.isNotEmpty() && typed.isEmpty() -> say(DeleteAccountMessage.UsernameMissing)
            typed != handle -> say(DeleteAccountMessage.WrongUsername)
            else -> whileBusy { showDeletion(backend.accountDeletion.request()) }
        }
    }

    /** Reads what the page is about, and starts at the step the last log-in allows. */
    private suspend fun readFacts(): DataResult<DeleteAccountFacts> {
        val account = when (val answer = backend.accountDeletion.read()) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value
        }
        return backend.myProfile.own().map { profile ->
            // A closing account never gets here: the closing page has taken this screen's place.
            val open = account as? AccountDeletion.Open
            if (open?.signedInRecently == true) goTo(DeleteAccountStep.Username)
            DeleteAccountFacts(profile.handle, open?.deletionDays ?: 0)
        }
    }

    /** The code is on its way. */
    private fun showCodeStep() {
        codeSentAt = now()
        current.update { it.copy(canSendAgainAt = now() + waitBetweenEmails) }
        goTo(DeleteAccountStep.Code)
    }

    /** How logging in again went; [wrong] is the message for a wrong password or code. */
    private fun showLogIn(result: SignInResult, wrong: DeleteAccountMessage) {
        when (result) {
            SignInResult.SignedIn -> goTo(DeleteAccountStep.Username)
            SignInResult.WrongDetails -> say(wrong)
            SignInResult.ExpiredCode -> {
                // An expired code never works again, so the boxes empty and a new one can be sent.
                current.update { it.copy(code = "", canSendAgainAt = null) }
                say(DeleteAccountMessage.ExpiredCode)
            }
            SignInResult.TooManyTries, is SignInResult.Paused -> say(DeleteAccountMessage.TooManyTries)
            else -> say(DeleteAccountMessage.CouldNotLogIn)
        }
    }

    /** How closing the account went. */
    private fun showDeletion(result: DataResult<Unit>) {
        when {
            result is DataResult.Success -> current.value = DeleteAccountState(isDone = true)
            // The page stayed open so long that the log-in is no longer fresh.
            (result as DataResult.Failure).hint == SIGN_IN_AGAIN_HINT -> {
                goTo(DeleteAccountStep.Password)
                say(DeleteAccountMessage.LogInAgain)
            }
            else -> say(DeleteAccountMessage.CouldNotDelete)
        }
    }

    /** Moves to a step and forgets what was typed on the one before. */
    private fun goTo(step: DeleteAccountStep) =
        current.update { it.copy(step = step, password = "", code = "", username = "", message = null) }

    /** Shows one message. */
    private fun say(message: DeleteAccountMessage) =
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
