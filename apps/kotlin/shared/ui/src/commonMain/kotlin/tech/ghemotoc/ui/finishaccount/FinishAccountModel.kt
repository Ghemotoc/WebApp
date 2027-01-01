/*
 * Finishing an account: the date of birth, and the email that isn't confirmed yet (S1-E16-37; on
 * the website src/features/finish-account/, story DOB-1b).
 * Who calls it: FinishAccountScreen. FinishAccountModelTest covers it.
 * What it calls next: FinishAccountRepository for the date, SignUpRepository for the email.
 */
package tech.ghemotoc.ui.finishaccount

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlin.time.Clock
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.rules.romanianDay
import tech.ghemotoc.data.BirthDateRefusal
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SendEmailResult
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.signin.JoinField
import tech.ghemotoc.ui.signin.JoinForm
import tech.ghemotoc.ui.signin.JoinProblem
import tech.ghemotoc.ui.signin.problemsIn

/** The least time between two emails, as at joining. */
private val waitBetweenEmails = 1.minutes

/** What became of "Send again". */
enum class EmailAnswer { Sent, TooSoon, Failed }

/**
 * The page.
 *
 * @property problems what is wrong with the boxes; the first of them gets the focus.
 * @property problemRound goes up with each refused Save, so the focus moves again.
 * @property refusal why the date wasn't saved, or null.
 * @property hasSavedDate the date was saved while the email is still open.
 * @property isDone nothing is missing any more, so the page can close.
 */
data class FinishAccountState(
    val form: JoinForm = JoinForm(),
    val problems: Map<JoinField, JoinProblem> = emptyMap(),
    val problemRound: Int = 0,
    val refusal: BirthDateRefusal? = null,
    val isSaving: Boolean = false,
    val hasSavedDate: Boolean = false,
    val isDone: Boolean = false,
    val emailAnswer: EmailAnswer? = null,
    val isSendingEmail: Boolean = false,
    val canSendAgainAt: Instant? = null,
)

/** Keeps what is typed while the phone turns. */
class FinishAccountViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The steps. */
    val model = FinishAccountModel(viewModelScope, backend) { Clock.System.now() }
}

/** The steps. @param now the time, from the phone's clock. */
class FinishAccountModel(
    private val scope: CoroutineScope,
    private val backend: GhemotocBackend,
    private val now: () -> Instant,
) {
    /** What is still missing. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { backend.finishAccount.read() }

    private val current = MutableStateFlow(FinishAccountState())

    /** What the page draws beside [loader]. */
    val state: StateFlow<FinishAccountState> = current.asStateFlow()

    /** One of the date's boxes changed. The three share one message, so it goes with any of them. */
    fun change(field: JoinField, typed: String) = current.update {
        if (it.isSaving) it else it.copy(form = it.form.with(field, typed), problems = emptyMap(), refusal = null)
    }

    /** Saves the date once. */
    fun save() {
        if (current.value.isSaving) return
        // Step 1: say what is missing or isn't a day.
        val today = romanianDay(now())
        val form = current.value.form
        val problems = problemsIn(form, today, isFinishing = true)
        val day = form.birthDate(today)
        if (day == null || problems.isNotEmpty()) {
            return current.update { it.copy(problems = problems, problemRound = it.problemRound + 1, refusal = null) }
        }
        // Step 2: save, and close the page when nothing else is missing.
        current.update { it.copy(isSaving = true, refusal = null) }
        scope.launch {
            val refusal = backend.finishAccount.saveBirthDate(day)
            val hasMore = loader.content?.needsEmail == true
            current.update {
                it.copy(isSaving = false, refusal = refusal, hasSavedDate = refusal == null, isDone = refusal == null && !hasMore)
            }
            // "Already saved" too: another phone was faster, so the page is out of date.
            if (hasMore || refusal == BirthDateRefusal.AlreadySet) loader.reloadAfterChange()
        }
    }

    /** Emails the confirmation link to [email] again. */
    fun sendAgain(email: String) {
        if (current.value.isSendingEmail) return
        current.update { it.copy(isSendingEmail = true, emailAnswer = null) }
        scope.launch {
            val answer = when (backend.signUp.resendConfirmation(email)) {
                SendEmailResult.Sent -> EmailAnswer.Sent
                SendEmailResult.TooManyTries -> EmailAnswer.TooSoon
                is SendEmailResult.Failed -> EmailAnswer.Failed
            }
            val canSendAgainAt = if (answer == EmailAnswer.Failed) null else now() + waitBetweenEmails
            current.update { it.copy(isSendingEmail = false, emailAnswer = answer, canSendAgainAt = canSendAgainAt) }
        }
    }
}
