/*
 * The steps of a report: why, details, sent (APPS-HUB-2; boards J12, J12b and J12c).
 * Who calls it: ReportSheet, which draws the step it is on.
 * What it calls next: ReportRepository.report() → report_item(), which refuses one's own items
 * and applies the hourly limit.
 *
 * What the member typed is sent and never logged (CLAUDE.md rule 12).
 */
package tech.ghemotoc.ui.reporting

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.CopiedWork
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ReportReceipt
import tech.ghemotoc.data.ReportRepository

/** How much a reporter may write; the database checks the same (src/schemas/report.ts). */
const val REPORT_DETAILS_MAX_LENGTH = 2_000

/**
 * What is reported.
 *
 * @property type the kind of content.
 * @property reference a username for a profile, the item's ID for anything else; never shown.
 * @property label how the reporter knows it: a story's title, "@inkwolf".
 */
data class ReportedItem(val type: ReportableType, val reference: String, val label: String)

/** Why a report didn't go through, in the words of the website's form. */
enum class ReportFailure { DetailsTooLong, SignedOut, Refused, TooMany, Paused, Unreachable }

/** The step on screen. */
sealed interface ReportStep {
    /** Pick a reason. */
    data object Reasons : ReportStep

    /** Add details for [reason] and send. */
    data class Details(val reason: ReportReason) : ReportStep

    /** The confirmation of receipt (DSA art. 16(4)). */
    data class Sent(val receipt: ReportReceipt) : ReportStep
}

/**
 * Everything the sheet draws.
 *
 * @property details what the member typed; kept when they go back to pick another reason.
 * @property copiedWork where the text was copied from, for the one reason that asks.
 * @property isSending true while the report is on its way.
 * @property failure what went wrong with the last try.
 */
data class ReportState(
    val step: ReportStep = ReportStep.Reasons,
    val details: String = "",
    val copiedWork: CopiedWork = CopiedWork(),
    val isSending: Boolean = false,
    val failure: ReportFailure? = null,
)

/** The words for a failed call: what the member can do about it. */
internal fun reportFailureFor(problem: DataProblem): ReportFailure = when (problem) {
    // report_item() answers "insufficient privilege" when nobody is signed in.
    DataProblem.SignedOut, DataProblem.NotAllowed -> ReportFailure.SignedOut
    DataProblem.Refused, DataProblem.NotFound -> ReportFailure.Refused
    DataProblem.TooMany -> ReportFailure.TooMany
    DataProblem.Paused -> ReportFailure.Paused
    DataProblem.Offline, DataProblem.ServerError, DataProblem.Unknown -> ReportFailure.Unreachable
}

/**
 * Moves one report through its steps.
 *
 * @param scope runs the call; cancelling it stops waiting for the answer.
 * @param reports sends the report.
 */
class ReportFlow(private val scope: CoroutineScope, private val reports: ReportRepository) {
    private val current = MutableStateFlow(ReportState())

    /** What the sheet draws. */
    val state: StateFlow<ReportState> = current.asStateFlow()

    /** A reason was picked: on to the details. */
    fun pickReason(reason: ReportReason) = current.update { it.copy(step = ReportStep.Details(reason)) }

    /** Back to the reasons, with the typed details kept. Ignored while the report is on its way. */
    fun backToReasons() = current.update {
        if (it.isSending) it else it.copy(step = ReportStep.Reasons, failure = null)
    }

    /** The member typed; the last problem no longer applies. What is on its way can't change. */
    fun writeDetails(details: String) = current.update {
        if (it.isSending) it else it.copy(details = details, failure = null)
    }

    /** The member said where the text was copied from. */
    fun writeCopiedWork(copiedWork: CopiedWork) = current.update {
        if (it.isSending) it else it.copy(copiedWork = copiedWork, failure = null)
    }

    /**
     * The sheet closed. After a sent report the next one starts empty; an unfinished one is kept,
     * because a sheet is easily swiped away by accident.
     */
    fun close() = current.update { if (it.step is ReportStep.Sent) ReportState() else it }

    /** Checks the details, then sends the report about [item]. A double tap sends it once. */
    fun send(item: ReportedItem) {
        // Step 1: only the details step sends, and only one report at a time.
        val state = current.value
        val reason = (state.step as? ReportStep.Details)?.reason ?: return
        if (state.isSending) return

        // Step 2: too long is caught here, so nothing typed is lost to a refusal.
        if (state.details.trim().length > REPORT_DETAILS_MAX_LENGTH) {
            current.value = state.copy(failure = ReportFailure.DetailsTooLong)
            return
        }

        // Step 3: send, then show the receipt or what went wrong.
        current.value = state.copy(isSending = true, failure = null)
        scope.launch {
            val answer = reports.report(item.type, item.reference, reason, state.details, state.copiedWork)
            current.value = when (answer) {
                is DataResult.Success -> ReportState(step = ReportStep.Sent(answer.value))
                is DataResult.Failure -> state.copy(failure = reportFailureFor(answer.problem))
            }
        }
    }
}
