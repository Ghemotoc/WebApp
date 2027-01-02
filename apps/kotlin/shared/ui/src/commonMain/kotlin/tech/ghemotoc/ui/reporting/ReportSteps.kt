/*
 * The steps of the Report window: the form, where a text was copied from, sent (APPS-HUB-2; boards J12, J12b, J12c).
 * Who calls it: ReportSheet, inside its window.
 * What it calls next: ReportWords.kt for the texts.
 */
package tech.ghemotoc.ui.reporting

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.data.CopiedWork
import tech.ghemotoc.data.ReportReceipt
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__ageCheck__continue
import tech.ghemotoc.ui.resources.appReporting__receivedNow
import tech.ghemotoc.ui.resources.reporting__copied__author
import tech.ghemotoc.ui.resources.reporting__copied__passage
import tech.ghemotoc.ui.resources.reporting__copied__reference
import tech.ghemotoc.ui.resources.reporting__copied__title
import tech.ghemotoc.ui.resources.reporting__copied__titleHelps
import tech.ghemotoc.ui.resources.reporting__dialog__anonymous
import tech.ghemotoc.ui.resources.reporting__dialog__details
import tech.ghemotoc.ui.resources.reporting__dialog__detailsHint
import tech.ghemotoc.ui.resources.reporting__dialog__send
import tech.ghemotoc.ui.resources.reporting__dialog__sending
import tech.ghemotoc.ui.resources.reporting__sent__body
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The form: what is reported, who to call in danger, why, and anything else. */
@Composable
internal fun FormStep(item: ReportedItem, help: HelpNumbers, state: ReportState, actions: ReportActions) {
    SafetyContactsBlock(help, actions.pickCountry)
    // The item starts the sentence here: "The comment by …".
    val reported = item.label.replaceFirstChar { it.titlecase() }
    MetaText(stringResource(Res.string.reporting__dialog__anonymous, reported))
    ChoiceRows(
        ReportReason.entries,
        state.reason,
        nameOf = { stringResource(labelFor(it)) },
        hintOf = { stringResource(hintFor(it)) },
        onPick = actions.pickReason,
    )
    DetailsField(state, actions.writeDetails)
}

/** The second step, for copied text only (board J12b). */
@Composable
internal fun CopiedTextStep(state: ReportState, actions: ReportActions) {
    CopiedWorkFields(state.copiedWork, isLocked = state.isSending, actions.writeCopiedWork)
}

/** Send report, or Continue before the questions about copied text. */
@Composable
internal fun SendButton(state: ReportState, onSend: () -> Unit) {
    val words = when {
        state.isSending -> Res.string.reporting__dialog__sending
        state.hasNextStep -> Res.string.account__ageCheck__continue
        else -> Res.string.reporting__dialog__send
    }
    MainButton(stringResource(words), onSend, isResting = state.isSending)
}

/** "Anything else? (optional)", locked while the report is on its way. */
@Composable
private fun DetailsField(state: ReportState, onWrite: (String) -> Unit) {
    val hint = stringResource(Res.string.reporting__dialog__detailsHint, REPORT_DETAILS_MAX_LENGTH.toString())
    TextField(
        stringResource(Res.string.reporting__dialog__details),
        state.details,
        onWrite,
        // Too long: the hint with the limit turns into the problem.
        problem = hint.takeIf { state.failure == ReportFailure.DetailsTooLong },
        hint = hint,
        minLines = 3,
        isLocked = state.isSending,
    )
}

/** Where the text was copied from; each field may stay empty. */
@Composable
private fun CopiedWorkFields(work: CopiedWork, isLocked: Boolean, onWrite: (CopiedWork) -> Unit) {
    MetaText(stringResource(Res.string.reporting__copied__titleHelps))
    CopiedField(Res.string.reporting__copied__title, work.title, isLocked) { onWrite(work.copy(title = it)) }
    CopiedField(Res.string.reporting__copied__author, work.author, isLocked) { onWrite(work.copy(author = it)) }
    CopiedField(Res.string.reporting__copied__reference, work.reference, isLocked) { onWrite(work.copy(reference = it)) }
    CopiedField(Res.string.reporting__copied__passage, work.sourcePassage, isLocked, lines = 3) {
        onWrite(work.copy(sourcePassage = it))
    }
}

/** One field about the published work. */
@Composable
private fun CopiedField(
    label: StringResource,
    value: String,
    isLocked: Boolean,
    lines: Int = 1,
    onWrite: (String) -> Unit,
) {
    TextField(stringResource(label), value, onWrite, minLines = lines, isLocked = isLocked)
}

/** Thanks, who reads it, and the reference to keep. */
@Composable
internal fun SentStep(receipt: ReportReceipt) {
    // Announced as one: the step replaces the form under the reader's finger.
    Column(
        Modifier.semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        WindowText(stringResource(Res.string.reporting__sent__body))
        Text(
            stringResource(Res.string.appReporting__receivedNow, receipt.reportReference),
            Modifier.fillMaxWidth(),
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
        )
    }
}
