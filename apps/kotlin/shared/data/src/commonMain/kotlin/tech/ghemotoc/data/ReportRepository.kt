/*
 * Reports a story, chapter, comment, profile or anything else members make (APPS-3).
 * Who calls it: the Report sheet every content screen opens (CLAUDE.md rule 6: a report button
 * on every content type, in the apps too).
 * What it calls next: report_item(), the one reporting function the website uses (S1-E10-01).
 */
package tech.ghemotoc.data

import tech.ghemotoc.core.database.ReportItemRpc
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.core.database.ReportableType

/** What the member sees after a report: its reference and when it arrived. */
data class ReportReceipt(val reportReference: String, val receivedAt: String)

/** Sends reports. */
class ReportRepository(private val calls: DatabaseCalls) {
    /**
     * Reports one item. [itemReference] is a username for a profile and the item's ID for
     * anything else, as in the website's ReportButton (architecture 1.7.11).
     * Returns the receipt, or the problem when the database refused it.
     */
    suspend fun report(
        itemType: ReportableType,
        itemReference: String,
        reason: ReportReason,
        details: String? = null,
    ): DataResult<ReportReceipt> {
        // Step 1: send the report; blank details are left out rather than saved as "".
        val args = ReportItemRpc.Args(
            itemType = itemType,
            itemReference = itemReference,
            reason = reason,
            details = details?.trim()?.ifEmpty { null },
        )
        val answer = calls.call(ReportItemRpc.NAME, args, ReportItemRpc.Args.serializer(), ReportItemRpc.result)
        // Step 2: the function answers one row; no row means it was not saved.
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> {
                val row = answer.value.firstOrNull()
                if (row == null) {
                    DataResult.Failure(DataProblem.Unknown)
                } else {
                    DataResult.Success(ReportReceipt(row.reportReference, row.receivedAt))
                }
            }
        }
    }
}
