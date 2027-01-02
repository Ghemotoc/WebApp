/*
 * What happens on Log in, without any drawing (APPS-3f; boards H05 and H05c to H05h, and H06
 * Reset password).
 * Who calls it: SignInViewModel, and LogInPage through it.
 * What it calls next: SignInRepository, which holds the pause, the wrong-try count and the check
 * that keeps website-only accounts out of the apps.
 *
 * It is a plain class with its clock and scope handed in, so every step is tested without a
 * phone. The rules match the website's useSignInForm() and useLogInCode().
 */
package tech.ghemotoc.ui.signin

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.SendEmailResult
import tech.ghemotoc.data.SignInRepository
import tech.ghemotoc.data.SignInResult
import kotlin.time.Duration.Companion.hours
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import kotlin.time.Instant

/** How many digits a log-in code has. */
const val CODE_LENGTH: Int = 6

/** How long a code lasts (otp_expiry in supabase/config.toml). */
internal val codeLifetime = 1.hours

/** The wait before another email can be sent, here, on Join free and on Delete account. */
internal val waitBetweenEmails = 60.seconds

/** The page Log in shows. */
enum class LogInStep { Form, Code, Paused, Reset, ResetSent }

/** What Log in has to say; LogInPage holds the words. */
enum class LogInMessage {
    EmailMissing,
    PasswordMissing,
    CodeMissing,
    WrongDetails,
    WrongCode,
    ExpiredCode,
    NotConfirmed,
    TooManyTries,
    Banned,
    WebsiteOnly,
    Unreachable,
}

/**
 * Everything Log in shows.
 * @property isBusy true while an answer is awaited; the buttons rest meanwhile.
 * @property pausedMinutes minutes left of a pause, rounded up.
 * @property messageRound goes up with each message, so the focus moves again for the same one.
 * @property canSendAgainAt when another email can be sent, or null when it can be now.
 */
data class LogInState(
    val step: LogInStep = LogInStep.Form,
    val email: String = "",
    val password: String = "",
    val code: String = "",
    val message: LogInMessage? = null,
    val messageRound: Int = 0,
    val isBusy: Boolean = false,
    val pausedMinutes: Int = 0,
    val canSendAgainAt: Instant? = null,
) {
    // Written by hand so a crash report or log can never hold a password, code or address (rule 12).
    override fun toString(): String = "LogInState(step=$step, message=$message, isBusy=$isBusy)"
}

/**
 * Runs Log in.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param now the time, from the phone's clock.
 * @param onSignedIn a member is in: the screen can close.
 * @param onNeedsToJoin the account exists but never finished joining: ask for the rest.
 */
class LogInFlow(
    private val scope: CoroutineScope,
    private val signIn: SignInRepository,
    private val now: () -> Instant,
    private val onSignedIn: () -> Unit,
    private val onNeedsToJoin: () -> Unit,
) {
    private val current = MutableStateFlow(LogInState())
    private var codeSentAt: Instant? = null

    /** The code last sent by itself, so typing its last digit again doesn't count a second try. */
    private var lastTriedCode: String? = null

    /** What the page draws. */
    val state: StateFlow<LogInState> = current.asStateFlow()

    /** Puts [email] in the field, unless something stands there already. */
    fun startWith(email: String) = current.update { if (it.email.isBlank()) it.copy(email = email) else it }

    /** The email field changed. */
    fun changeEmail(email: String) = current.update { it.copy(email = email, message = null) }

    /** The password field changed. */
    fun changePassword(password: String) = current.update { it.copy(password = password, message = null) }

    /** The code field changed: digits only, and the sixth one logs in by itself. */
    fun changeCode(typed: String) {
        // While a code is being checked the boxes don't move.
        if (current.value.isBusy) return
        val code = typed.filter { it in '0'..'9' }.take(CODE_LENGTH)
        if (code == current.value.code) return
        current.update { it.copy(code = code, message = null) }
        if (code.length == CODE_LENGTH && code != lastTriedCode) submitCode()
    }

    /** Log in with the password. */
    fun submitPassword() {
        val answers = current.value
        when {
            answers.isBusy -> return
            answers.email.isBlank() -> say(LogInMessage.EmailMissing)
            answers.password.isEmpty() -> say(LogInMessage.PasswordMissing)
            else -> whileBusy {
                show(signIn.withPassword(answers.email, answers.password), wrong = LogInMessage.WrongDetails)
            }
        }
    }

    /** "Email me a code", and "Send a new code" on the code page. */
    fun sendCode() {
        val answers = current.value
        if (answers.isBusy || isWaiting()) return
        if (answers.email.isBlank()) return say(LogInMessage.EmailMissing)
        whileBusy {
            if (showSent(signIn.sendCode(answers.email))) {
                codeSentAt = now()
                lastTriedCode = null
                current.update { it.copy(step = LogInStep.Code, code = "", password = "") }
            }
        }
    }

    /** Log in with the code. */
    fun submitCode() {
        val answers = current.value
        if (answers.isBusy) return
        if (answers.code.length < CODE_LENGTH) return say(LogInMessage.CodeMissing)
        lastTriedCode = answers.code
        val sentAt = codeSentAt
        val isExpired = sentAt != null && now() - sentAt >= codeLifetime
        whileBusy {
            show(signIn.withCode(answers.email, answers.code, isExpired), wrong = LogInMessage.WrongCode)
        }
    }

    /** Opens Reset password with the email already typed. */
    fun openReset() = goTo(LogInStep.Reset)

    /** "Send reset link", and sending it again. */
    fun sendResetLink() {
        val answers = current.value
        if (answers.isBusy || isWaiting()) return
        if (answers.email.isBlank()) return say(LogInMessage.EmailMissing)
        whileBusy {
            if (showSent(signIn.sendResetLink(answers.email))) {
                current.update { it.copy(step = LogInStep.ResetSent) }
            }
        }
    }

    /** "Back to log in", from any other step. */
    fun backToForm() = goTo(LogInStep.Form)

    /** Moves to a step, keeping only the email address. */
    private fun goTo(step: LogInStep) {
        if (current.value.isBusy) return
        codeSentAt = null
        lastTriedCode = null
        current.update { LogInState(step = step, email = it.email) }
    }

    /** True while the last email is too recent for another. */
    private fun isWaiting(): Boolean = current.value.canSendAgainAt?.let { now() < it } ?: false

    /** Shows one message. */
    private fun say(message: LogInMessage) = current.update {
        it.copy(message = message, messageRound = it.messageRound + 1)
    }

    /** Runs [work] with the buttons resting. */
    private fun whileBusy(work: suspend () -> Unit) {
        current.update { it.copy(isBusy = true, message = null) }
        scope.launch {
            try {
                work()
            } finally {
                current.update { it.copy(isBusy = false) }
            }
        }
    }

    /** Shows how sending an email went. @return true when it was sent. */
    private fun showSent(result: SendEmailResult): Boolean {
        when (result) {
            SendEmailResult.Sent -> current.update { it.copy(canSendAgainAt = now() + waitBetweenEmails) }
            SendEmailResult.TooManyTries -> say(LogInMessage.TooManyTries)
            is SendEmailResult.Failed -> say(LogInMessage.Unreachable)
        }
        return result == SendEmailResult.Sent
    }

    /** Shows how a try went; [wrong] is the message for a wrong password or code. */
    private fun show(result: SignInResult, wrong: LogInMessage) {
        when (result) {
            SignInResult.SignedIn -> finish(onSignedIn)
            SignInResult.NeedsToJoin -> finish(onNeedsToJoin)
            is SignInResult.Paused -> current.update {
                it.copy(step = LogInStep.Paused, password = "", code = "", pausedMinutes = minutesUntil(result.until))
            }
            SignInResult.ExpiredCode -> {
                // An expired code never works again, so the boxes empty and a new one can be sent.
                current.update { it.copy(code = "", message = LogInMessage.ExpiredCode, canSendAgainAt = null) }
            }
            SignInResult.WrongDetails -> say(wrong)
            SignInResult.EmailNotConfirmed -> say(LogInMessage.NotConfirmed)
            SignInResult.TooManyTries -> say(LogInMessage.TooManyTries)
            SignInResult.Banned -> say(LogInMessage.Banned)
            SignInResult.WebsiteOnly -> say(LogInMessage.WebsiteOnly)
            is SignInResult.Failed -> say(LogInMessage.Unreachable)
            // Only Google's and Apple's pages end like this (CompanySignInFlow).
            SignInResult.Cancelled, SignInResult.HasAccountAlready -> Unit
        }
    }

    /** Forgets what was typed, then hands over. */
    private fun finish(next: () -> Unit) {
        current.value = LogInState()
        next()
    }

    /** Whole minutes until [end], rounded up and never less than one. */
    private fun minutesUntil(end: Instant): Int {
        val left = end - now()
        val wholeMinutes = left.inWholeMinutes.toInt()
        val roundedUp = if (left > wholeMinutes.minutes) wholeMinutes + 1 else wholeMinutes
        return roundedUp.coerceAtLeast(1)
    }
}
