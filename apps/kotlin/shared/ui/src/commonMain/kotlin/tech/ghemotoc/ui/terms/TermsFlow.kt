/*
 * Saying yes to new terms (S1-E16-37; on the website useLegalAcceptance.ts, story S1-E14-01).
 * Who calls it: TermsCard on Home, TermsMessage on Write and TermsWindow over a text that
 * was refused. FinishAccountModelTest covers it.
 * What it calls next: LegalUpdateRepository.
 */
package tech.ghemotoc.ui.terms

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.LegalUpdate
import tech.ghemotoc.data.LegalUpdateRepository

/**
 * Where the yes stands.
 *
 * @property waiting what the window shows; empty while it is closed.
 * @property hasFailed the yes couldn't be saved.
 * @property reason why the last text was refused, or null until that is known.
 */
data class TermsState(
    val waiting: List<LegalUpdate> = emptyList(),
    val isSaving: Boolean = false,
    val hasFailed: Boolean = false,
    val reason: RefusalReason? = null,
)

/** Why a text was refused: new terms wait for a yes, or something else that the screen itself says. */
enum class RefusalReason { NewTerms, Other }

/** Keeps a press on its way while the phone turns. */
class TermsViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    /** The steps. */
    val flow = TermsFlow(viewModelScope, backend.legalUpdates, language)
}

/** The steps. @param language the app's language, kept with the yes. */
class TermsFlow(
    private val scope: CoroutineScope,
    private val repository: LegalUpdateRepository,
    private val language: String,
) {
    private val current = MutableStateFlow(TermsState())

    /** What the box or the window draws. */
    val state: StateFlow<TermsState> = current.asStateFlow()

    /** A text was refused: opens the window when it is because of new terms. Asks once for each try. */
    fun askWhy() {
        if (current.value.reason != null) return
        scope.launch {
            val updates = (repository.waiting() as? DataResult.Success)?.value.orEmpty()
            val reason = if (updates.isEmpty()) RefusalReason.Other else RefusalReason.NewTerms
            current.value = TermsState(waiting = updates, reason = reason)
        }
    }

    /** The text is sent again, so an older reason no longer counts. */
    fun startOver() {
        current.value = TermsState()
    }

    /** The window goes; the text behind it stays. */
    fun close() {
        if (!current.value.isSaving) current.value = TermsState(reason = current.value.reason)
    }

    /** Says yes to [updates], once, then runs [onAccepted]. */
    fun accept(updates: List<LegalUpdate>, onAccepted: () -> Unit = {}) {
        if (current.value.isSaving) return
        current.update { it.copy(isSaving = true, hasFailed = false) }
        scope.launch {
            when (repository.accept(updates, language)) {
                is DataResult.Failure -> current.update { it.copy(isSaving = false, hasFailed = true) }
                is DataResult.Success -> {
                    current.value = TermsState(reason = current.value.reason)
                    onAccepted()
                }
            }
        }
    }
}
