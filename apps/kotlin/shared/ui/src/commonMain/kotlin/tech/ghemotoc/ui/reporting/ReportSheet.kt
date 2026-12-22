/*
 * The Report sheet, the one way to report anything in the apps (APPS-HUB-2; boards J12, J12b and
 * J12c; CLAUDE.md rule 6: every content type can be reported).
 * Who calls it: the story page, and later every screen with something to report.
 * What it calls next: ReportFlow for the steps; ReportSteps.kt draws each one.
 *
 * Material's bottom sheet on both phones: swiping it down, the system's back and VoiceOver's
 * escape close it.
 */
package tech.ghemotoc.ui.reporting

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.data.ReportRepository
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps a report while the phone turns. */
class ReportViewModel(reports: ReportRepository) : ViewModel() {
    /** The steps of the report. */
    val flow = ReportFlow(viewModelScope, reports)
}

/** What a tap in the sheet can do. */
class ReportActions(
    val pickReason: (ReportReason) -> Unit,
    val backToReasons: () -> Unit,
    val writeDetails: (String) -> Unit,
    val send: () -> Unit,
    val close: () -> Unit,
)

/**
 * Asks why [item] is reported and sends it.
 *
 * @param item what is reported.
 * @param onClose the sheet is gone; the screen stops drawing it.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ReportSheet(item: ReportedItem, onClose: () -> Unit) {
    val reports = LocalGhemotocBackend.current.reports
    // One per item, so words typed about one story never end up in a report about another.
    val flow = viewModel(key = "report-${item.type}-${item.reference}") { ReportViewModel(reports) }.flow
    val state by flow.state.collectAsStateWithLifecycle()
    val close = {
        flow.close()
        onClose()
    }
    val actions = ReportActions(flow::pickReason, flow::backToReasons, flow::writeDetails, { flow.send(item) }, close)
    ModalBottomSheet(
        onDismissRequest = close,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
        containerColor = GhemotocTokens.colors.paper,
    ) {
        ReportStepContent(item, state, actions)
    }
}

/** The step on screen, for a given [state] and no database: what previews and tests draw. */
@Composable
fun ReportStepContent(item: ReportedItem, state: ReportState, actions: ReportActions) {
    // A new key for each step: the next one starts at its top, not where the last was scrolled to.
    key(state.step) {
        Column(
            Modifier
                .fillMaxWidth()
                .imePadding()
                .verticalScroll(rememberScrollState())
                .padding(start = 20.dp, end = 20.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            when (val step = state.step) {
                ReportStep.Reasons -> ReasonsStep(item, actions.pickReason)
                is ReportStep.Details -> DetailsStep(step.reason, state, actions)
                is ReportStep.Sent -> SentStep(step.receipt, actions.close)
            }
        }
    }
}
