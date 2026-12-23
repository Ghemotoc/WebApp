/*
 * The three steps of the Report sheet: why, details, sent (APPS-HUB-2; boards J12, J12b, J12c).
 * Who calls it: ReportStepContent.
 * What it calls next: ReportWords.kt for the texts.
 */
package tech.ghemotoc.ui.reporting

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.data.CopiedWork
import tech.ghemotoc.data.ReportReceipt
import tech.ghemotoc.data.SafetyContacts
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReporting__backToReasons
import tech.ghemotoc.ui.resources.appReporting__reasonLine
import tech.ghemotoc.ui.resources.appReporting__receivedNow
import tech.ghemotoc.ui.resources.reporting__copied__author
import tech.ghemotoc.ui.resources.reporting__copied__passage
import tech.ghemotoc.ui.resources.reporting__copied__reference
import tech.ghemotoc.ui.resources.reporting__copied__title
import tech.ghemotoc.ui.resources.reporting__copied__titleHelps
import tech.ghemotoc.ui.resources.reporting__dialog__aPersonReads
import tech.ghemotoc.ui.resources.reporting__dialog__anonymous
import tech.ghemotoc.ui.resources.reporting__dialog__details
import tech.ghemotoc.ui.resources.reporting__dialog__detailsHint
import tech.ghemotoc.ui.resources.reporting__dialog__pickOne
import tech.ghemotoc.ui.resources.reporting__dialog__send
import tech.ghemotoc.ui.resources.reporting__dialog__sending
import tech.ghemotoc.ui.resources.reporting__sent__back
import tech.ghemotoc.ui.resources.reporting__sent__body
import tech.ghemotoc.ui.resources.reporting__sent__heading
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Step 1: what is reported, who to call in danger, then one row per reason. */
@Composable
internal fun ReasonsStep(item: ReportedItem, contacts: SafetyContacts?, onPick: (ReportReason) -> Unit) {
    SectionHeading(stringResource(titleFor(item.type)))
    SafetyContactsBlock(contacts)
    MetaText(stringResource(Res.string.reporting__dialog__anonymous, item.label))
    MetaText(stringResource(Res.string.reporting__dialog__pickOne))
    Column {
        ReportReason.entries.forEach { reason ->
            ReasonRow(reason, onClick = { onPick(reason) })
            HorizontalDivider(color = GhemotocTokens.colors.border)
        }
    }
}

/** One reason with what it covers; the whole row is the button. */
@Composable
private fun ReasonRow(reason: ReportReason, onClick: () -> Unit) {
    Column(
        Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onClick)
            .heightIn(min = GhemotocSize.touch)
            .padding(vertical = GhemotocSpace.medium),
    ) {
        Text(stringResource(labelFor(reason)), style = GhemotocText.label, color = GhemotocTokens.colors.heading)
        MetaText(stringResource(hintFor(reason)))
    }
}

/** Step 2: the chosen reason, room for details, and Send report. */
@Composable
internal fun DetailsStep(reason: ReportReason, state: ReportState, actions: ReportActions) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        IconButton(onClick = actions.backToReasons, enabled = !state.isSending) {
            Icon(GhemotocIcons.Back, contentDescription = stringResource(Res.string.appReporting__backToReasons))
        }
        SectionHeading(stringResource(Res.string.appReporting__reasonLine, stringResource(labelFor(reason))))
    }
    if (reason == ReportReason.COPIED_PUBLISHED_WORK) {
        CopiedWorkFields(state.copiedWork, isLocked = state.isSending, actions.writeCopiedWork)
    }
    DetailsField(state, actions.writeDetails)
    state.failure?.let { FailureText(it) }
    val sendText = if (state.isSending) Res.string.reporting__dialog__sending else Res.string.reporting__dialog__send
    MainButton(stringResource(sendText), onClick = actions.send, Modifier.fillMaxWidth())
    MetaText(stringResource(Res.string.reporting__dialog__aPersonReads))
}

/** "Anything else? (optional)", locked while the report is on its way. */
@Composable
private fun DetailsField(state: ReportState, onWrite: (String) -> Unit) {
    OutlinedTextField(
        value = state.details,
        onValueChange = onWrite,
        modifier = Modifier.fillMaxWidth(),
        enabled = !state.isSending,
        label = { Text(stringResource(Res.string.reporting__dialog__details)) },
        supportingText = {
            Text(stringResource(Res.string.reporting__dialog__detailsHint, REPORT_DETAILS_MAX_LENGTH.toString()))
        },
        isError = state.failure == ReportFailure.DetailsTooLong,
        minLines = 3,
        shape = RoundedCornerShape(GhemotocRadii.field),
    )
}

/** Where the text was copied from (board J12b); each field may stay empty. */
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
    OutlinedTextField(
        value = value,
        onValueChange = onWrite,
        modifier = Modifier.fillMaxWidth(),
        enabled = !isLocked,
        label = { Text(stringResource(label)) },
        singleLine = lines == 1,
        minLines = lines,
        shape = RoundedCornerShape(GhemotocRadii.field),
    )
}

/** What went wrong, read out by screen readers as soon as it appears. */
@Composable
private fun FailureText(failure: ReportFailure) {
    Text(
        text = stringResource(messageFor(failure)),
        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        style = GhemotocText.body,
        color = MaterialTheme.colorScheme.error,
    )
}

/** Step 3: thanks, who reads it, and the reference to keep. */
@Composable
internal fun SentStep(receipt: ReportReceipt, onClose: () -> Unit) {
    // Announced as one: the step replaces the form under the reader's finger.
    Column(
        Modifier.semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        SectionHeading(stringResource(Res.string.reporting__sent__heading))
        Text(
            stringResource(Res.string.reporting__sent__body),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
        )
        MetaText(stringResource(Res.string.appReporting__receivedNow, receipt.reportReference))
    }
    MainButton(stringResource(Res.string.reporting__sent__back), onClick = onClose, Modifier.fillMaxWidth())
}

/** A small supporting line. */
@Composable
private fun MetaText(text: String) {
    Text(text, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
}
