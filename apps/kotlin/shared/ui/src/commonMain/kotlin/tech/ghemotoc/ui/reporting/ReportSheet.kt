/*
 * The Report sheet, the one way to report anything in the apps (APPS-HUB-2; boards J12, J12b and
 * J12c; CLAUDE.md rule 6: every content type can be reported).
 * Who calls it: the story page, and later every screen with something to report.
 * What it calls next: ReportFlow for the steps; WindowPage around them, and ReportSteps.kt draws
 * each one.
 */
package tech.ghemotoc.ui.reporting

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.data.CopiedWork
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ReportRepository
import tech.ghemotoc.data.SafetyContactRepository
import tech.ghemotoc.data.SafetyContacts
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__done
import tech.ghemotoc.ui.resources.reporting__sent__heading
import tech.ghemotoc.ui.state.collectTyped

/** Keeps a report and the safety contacts while the phone turns. */
class ReportViewModel(reports: ReportRepository, private val safetyContacts: SafetyContactRepository) : ViewModel() {
    private val currentContacts = MutableStateFlow<SafetyContacts?>(null)
    private val currentCountry = MutableStateFlow<String?>(null)
    private var reading: Job? = null

    /** The steps of the report. */
    val flow = ReportFlow(viewModelScope, reports)

    /** Who to call in danger; null until they arrive, or when they can't be read. */
    val contacts: StateFlow<SafetyContacts?> = currentContacts.asStateFlow()

    /** The country picked under "Wrong country?", or null while nobody picked one. */
    val pickedCountry: StateFlow<String?> = currentCountry.asStateFlow()

    init {
        readContacts(country = null)
    }

    /** Shows the contacts of [country] in place of the reader's own (S1-E16-30). */
    fun pickCountry(country: String) {
        currentCountry.value = country
        // The numbers of the country before must never stand under the new one's name.
        currentContacts.value = null
        readContacts(country)
    }

    /** Reads the contacts of [country], or of the reader's own; a slower answer from before is dropped. */
    private fun readContacts(country: String?) {
        reading?.cancel()
        reading = viewModelScope.launch {
            val answer = safetyContacts.forReader(country)
            if (answer is DataResult.Success) currentContacts.value = answer.value
        }
    }
}

/**
 * Who to call in danger.
 *
 * @property country the country picked, else the one the contacts are for.
 */
internal class HelpNumbers(val contacts: SafetyContacts?, picked: String?) {
    val country: String? = picked ?: contacts?.countryCode
}

/** What a tap in the sheet can do. */
class ReportActions(
    val pickCountry: (String) -> Unit,
    val pickReason: (ReportReason) -> Unit,
    val backToForm: () -> Unit,
    val writeDetails: (String) -> Unit,
    val writeCopiedWork: (CopiedWork) -> Unit,
    val send: () -> Unit,
    val close: () -> Unit,
)

/**
 * Asks why [item] is reported and sends it.
 *
 * @param item what is reported.
 * @param onClose the sheet is gone; the screen stops drawing it.
 */
@Composable
fun ReportSheet(item: ReportedItem, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    // One per item, so words typed about one story never end up in a report about another.
    val model = viewModel(key = "report-${item.type}-${item.reference}") {
        ReportViewModel(backend.reports, backend.safetyContacts)
    }
    val flow = model.flow
    val contacts by model.contacts.collectAsStateWithLifecycle()
    val pickedCountry by model.pickedCountry.collectAsStateWithLifecycle()
    val state by flow.state.collectTyped()
    val close = {
        flow.close()
        onClose()
    }
    val actions = ReportActions(
        pickCountry = model::pickCountry,
        pickReason = flow::pickReason,
        backToForm = flow::backToForm,
        writeDetails = flow::writeDetails,
        writeCopiedWork = flow::writeCopiedWork,
        send = { flow.send(item) },
        close = close,
    )
    ReportWindow(item, state, HelpNumbers(contacts, pickedCountry), actions)
}

/** The step on screen in its window. */
@Composable
private fun ReportWindow(item: ReportedItem, state: ReportState, help: HelpNumbers, actions: ReportActions) {
    val step = state.step
    // The form is one step back, except while the report is on its way.
    val back = actions.backToForm.takeIf { step == ReportStep.CopiedText && !state.isSending }
    val buttons: (@Composable () -> Unit)? = when (step) {
        ReportStep.Form, ReportStep.CopiedText -> ({ SendButton(state, actions.send) })
        is ReportStep.Sent -> ({ MainButton(stringResource(Res.string.appLibrary__done), onClick = actions.close) })
    }
    // Details that are too long are marked at their own field.
    val problem = state.failure?.takeIf { it != ReportFailure.DetailsTooLong }?.let { stringResource(messageFor(it)) }
    // A new key for each step: the next one starts at its top, not where the last was scrolled to.
    WindowPage(titleOf(step, item), actions.close, onBack = back, buttons = buttons, problem = problem, contentKey = step) {
        when (step) {
            ReportStep.Form -> FormStep(item, help, state, actions)
            ReportStep.CopiedText -> CopiedTextStep(state, actions)
            is ReportStep.Sent -> SentStep(step.receipt)
        }
    }
}

/** What is reported, then the reason that has a step of its own, then that it is sent. */
@Composable
private fun titleOf(step: ReportStep, item: ReportedItem): String = when (step) {
    ReportStep.Form -> stringResource(titleFor(item.type))
    ReportStep.CopiedText -> stringResource(labelFor(ReportReason.COPIED_PUBLISHED_WORK))
    is ReportStep.Sent -> stringResource(Res.string.reporting__sent__heading)
}
