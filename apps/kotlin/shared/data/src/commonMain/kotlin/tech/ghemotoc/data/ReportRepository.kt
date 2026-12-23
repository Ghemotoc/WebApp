/*
 * Reports a story, chapter, comment, profile or anything else members make (APPS-3).
 * Who calls it: the Report sheet every content screen opens (CLAUDE.md rule 6: a report button
 * on every content type, in the apps too).
 * What it calls next: report_item(), the one reporting function the website uses (S1-E10-01).
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.ReportItemRpc
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.core.database.ReportableType

/** What the member sees after a report: its reference and when it arrived. */
data class ReportReceipt(val reportReference: String, val receivedAt: String)

/** The longest title, author, reference and passage the database takes (S1-E10-08; src/schemas/report.ts). */
private const val LONGEST_TITLE = 300
private const val LONGEST_AUTHOR = 200
private const val LONGEST_REFERENCE = 2000
private const val LONGEST_PASSAGE = 4000

/**
 * Where a copied text comes from, for "Copied from a published work" (board J12b). Every field may
 * stay empty: even a title alone helps.
 * @property reference a link, an ISBN or where to find the work.
 * @property sourcePassage the passage as it stands in the published work.
 * @property reportedPassage the passage the reader selected in the story.
 */
data class CopiedWork(
    val title: String = "",
    val author: String = "",
    val reference: String = "",
    val sourcePassage: String = "",
    val reportedPassage: String = "",
)

/** The fields as report_item() reads them: trimmed, cut to their limit, empty ones left out; null when none is left. */
internal fun CopiedWork.toCopyDetails(): JsonObject? {
    val fields = listOf(
        "sourceTitle" to title.trim().take(LONGEST_TITLE),
        "sourceAuthor" to author.trim().take(LONGEST_AUTHOR),
        "sourceReference" to reference.trim().take(LONGEST_REFERENCE),
        "sourcePassage" to sourcePassage.trim().take(LONGEST_PASSAGE),
        "reportedPassage" to reportedPassage.trim().take(LONGEST_PASSAGE),
    )
    val filled = fields.filter { (_, value) -> value.isNotEmpty() }
    if (filled.isEmpty()) return null
    return JsonObject(filled.associate { (name, value) -> name to JsonPrimitive(value) })
}

/** Sends reports. */
class ReportRepository(private val calls: DatabaseCalls) {
    /**
     * Reports one item. [itemReference] is a username for a profile and the item's ID for
     * anything else, as in the website's ReportButton (architecture 1.7.11).
     * [copiedWork] is sent only with the reason COPIED_PUBLISHED_WORK, the one that asks for it.
     * Returns the receipt, or the problem: TooMany (the hourly limit), Paused (a reporting pause),
     * NotAllowed (signed out) or Refused (the reader's own item, or one that is gone).
     */
    suspend fun report(
        itemType: ReportableType,
        itemReference: String,
        reason: ReportReason,
        details: String? = null,
        copiedWork: CopiedWork? = null,
    ): DataResult<ReportReceipt> {
        // Step 1: send the report; blank details are left out rather than saved as "".
        val args = ReportItemRpc.Args(
            itemType = itemType,
            itemReference = itemReference,
            reason = reason,
            details = details?.trim()?.ifEmpty { null },
            copyDetails = if (reason == ReportReason.COPIED_PUBLISHED_WORK) copiedWork?.toCopyDetails() else null,
        )
        val answer = calls.call(ReportItemRpc.NAME, args, ReportItemRpc.Args.serializer(), ReportItemRpc.result)
        // Step 2: the function answers one row; no row means it was not saved.
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> {
                val row = answer.value.firstOrNull()
                val reference = row?.reportReference
                if (reference == null) {
                    DataResult.Failure(DataProblem.Unknown)
                } else {
                    DataResult.Success(ReportReceipt(reference, row.receivedAt.orEmpty()))
                }
            }
        }
    }
}
