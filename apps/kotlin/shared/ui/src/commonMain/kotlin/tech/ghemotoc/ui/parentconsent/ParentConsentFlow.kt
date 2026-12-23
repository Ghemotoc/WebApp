/*
 * What happens on "Ask a parent or guardian", without any drawing (S1-E16-21; board H11).
 * Who calls it: ParentConsentViewModel, and ParentConsentScreen through it.
 * What it calls next: ParentConsentRepository. The website makes the link and emails it, so the
 * member never sees it (S1-E2-03).
 */
package tech.ghemotoc.ui.parentconsent

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.api.ConsentFailure
import tech.ghemotoc.core.api.ConsentRequest
import tech.ghemotoc.data.ConsentStatus
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ParentConsent
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.signin.isEmailAddress

/** The page on screen. */
sealed interface ParentStep {
    /** The email address and the language of the email. */
    data object Ask : ParentStep

    /** The email went out and nobody has answered yet. */
    data object Sent : ParentStep

    /** The parent said yes. */
    data object Agreed : ParentStep

    /** The parent took the yes back. */
    data object Withdrawn : ParentStep

    /** No parent has to agree. */
    data object NothingToDo : ParentStep
}

/** Picks the page from the database's answer, in the website's order. */
fun parentStepFor(consent: ParentConsent): ParentStep = when {
    consent.outcome != "ok" -> ParentStep.NothingToDo
    consent.status == ConsentStatus.Agreed && !consent.needsConsent -> ParentStep.Agreed
    !consent.needsConsent -> ParentStep.NothingToDo
    consent.status == ConsentStatus.Waiting -> ParentStep.Sent
    consent.status == ConsentStatus.Withdrawn -> ParentStep.Withdrawn
    else -> ParentStep.Ask
}

/**
 * Everything the screen shows.
 *
 * @property consent where the request stands, or loading, or the problem that stopped it.
 * @property isChangingEmail the form is open again although an email went out.
 * @property failure why the email wasn't sent.
 * @property wasSentAgain the same address got another email just now.
 */
data class ParentConsentState(
    val consent: ScreenState<ParentConsent> = ScreenState.Loading,
    val email: String = "",
    val language: ConsentRequest.Language = ConsentRequest.Language.EN,
    val isChangingEmail: Boolean = false,
    val failure: ConsentFailure.Error? = null,
    val wasSentAgain: Boolean = false,
    val isBusy: Boolean = false,
) {
    // Written by hand so a log can never hold the parent's address (rule 12).
    override fun toString(): String = "ParentConsentState($consent)"
}

/**
 * Runs the page.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param language the member's own language, which the email starts in.
 */
class ParentConsentFlow(
    private val scope: CoroutineScope,
    private val read: suspend () -> DataResult<ParentConsent>,
    private val ask: suspend (ConsentRequest) -> ConsentFailure.Error?,
    language: ConsentRequest.Language,
) {
    private val current = MutableStateFlow(ParentConsentState(language = language))

    /** What the screen draws. */
    val state: StateFlow<ParentConsentState> = current.asStateFlow()

    /** Reads where the request stands: on opening, and each time the member is back. */
    fun load() {
        scope.launch { refresh() }
    }

    /** Try again, after the page couldn't load. */
    fun tryAgain() {
        current.update { it.copy(consent = ScreenState.Loading) }
        load()
    }

    /** Typing in the email field; what was wrong with the last address goes. */
    fun changeEmail(email: String) = current.update { it.copy(email = email, failure = null) }

    /** Another language for the email. */
    fun pickLanguage(language: ConsentRequest.Language) = current.update { it.copy(language = language) }

    /** "Change the email": the form again. */
    fun openForm() = current.update { it.copy(isChangingEmail = true, failure = null, wasSentAgain = false) }

    /** Back from the form to the email that is on its way. */
    fun closeForm() = current.update { it.copy(isChangingEmail = false, failure = null, email = "") }

    /** "Send the email", to the address in the form. */
    fun send() {
        val shown = current.value
        val email = shown.email.trim()
        if (!isEmailAddress(email)) return current.update { it.copy(failure = ConsentFailure.Error.INVALID) }
        send(ConsentRequest(email, shown.language), isAgain = false)
    }

    /** "Send the email again": what was [sent] before, to the same address in the same language. */
    fun sendAgain(sent: ParentConsent) {
        val email = sent.parentEmail ?: return openForm()
        val language = if (sent.language == "ro") ConsentRequest.Language.RO else ConsentRequest.Language.EN
        send(ConsentRequest(email, language), isAgain = true)
    }

    /** Sends one email and shows how it went. */
    private fun send(request: ConsentRequest, isAgain: Boolean) {
        if (current.value.isBusy) return
        current.update { it.copy(isBusy = true, failure = null, wasSentAgain = false) }
        scope.launch {
            val failure = ask(request)
            if (failure != null) {
                // What was typed stays, so the address can be put right.
                current.update { it.copy(isBusy = false, failure = failure) }
                return@launch
            }
            refresh()
            current.update { it.copy(isBusy = false, isChangingEmail = false, email = "", wasSentAgain = isAgain) }
        }
    }

    /** Asks the database. A lost connection keeps what is on screen. */
    private suspend fun refresh() {
        when (val answer = read()) {
            is DataResult.Success -> current.update { it.copy(consent = ScreenState.Ready(answer.value)) }
            is DataResult.Failure -> current.update {
                if (it.consent is ScreenState.Ready) it else it.copy(consent = ScreenState.Problem(answer.problem))
            }
        }
    }
}

/** Keeps the page while the phone turns. @param language "ro" or "en". */
class ParentConsentViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    /** The page. */
    val flow = ParentConsentFlow(
        scope = viewModelScope,
        read = backend.parentConsent::read,
        ask = backend.parentConsent::ask,
        language = if (language == "ro") ConsentRequest.Language.RO else ConsentRequest.Language.EN,
    )
}
