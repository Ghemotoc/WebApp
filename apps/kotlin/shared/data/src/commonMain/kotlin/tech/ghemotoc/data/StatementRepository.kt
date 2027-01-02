/*
 * What moderators decided about a member's posts, the reports the member sent, appeals, and the
 * questions moderators ask about a report (S1-E16-37, S1-E16-97; on the website
 * src/features/statements/ and src/features/reporting/, stories S1-E10-04, S1-E10-07 and S1-E10-08).
 * Who calls it: Settings, Reports and decisions, and the page of one decision, through GhemotocBackend.statements.
 * What it calls next: my_statements(), my_reports(), submit_appeal(), my_report_detail_requests() and
 * answer_report_detail_request(). The database gives a member only their own, and says itself until
 * when a decision can be appealed.
 *
 * DSA art. 17 (the reasons of a decision), art. 16(5) (what came of a report) and art. 20 (appeals).
 * What the member writes is sent and never logged (CLAUDE.md rule 12).
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.database.AnswerReportDetailRequestRpc
import tech.ghemotoc.core.database.MyReportDetailRequestsRpc
import tech.ghemotoc.core.database.MyReportsRpc
import tech.ghemotoc.core.database.MyStatementsRpc
import tech.ghemotoc.core.database.SubmitAppealRpc

/** The longest explanation of an appeal; the database checks the same. */
const val APPEAL_MAX_LENGTH = 4_000

/** The longest answer to a moderator's question; the database checks the same. */
const val REPORT_ANSWER_MAX_LENGTH = 4_000

/**
 * One decision, with its reasons. Kinds stay in the database's own words, so that a kind added later
 * doesn't keep the page from opening.
 *
 * @property reference its name, such as "S-000123".
 * @property action what was done, such as "hide" or "suspend".
 * @property facts the moderator's words to the member, or null.
 * @property keptTextWords the member's own words the decision is about, as they were on [keptTextAt]; null on most.
 * @property ground "law" for a rule of law, else the terms.
 * @property groundKey the rule, such as "harassment".
 * @property wasFoundAutomatically a machine noticed it; [wasDecidedAutomatically] a machine also decided.
 * @property wasTranslated a machine translated the text for the moderator (DSA art. 17(3)(c)).
 * @property banCanEnd true for a ban that ends after some years.
 * @property isWithinAppealTime the six months last; [canAppeal] they last and no appeal is open.
 */
@Serializable
data class Decision(
    val reference: String,
    val action: String,
    @SerialName("item_summary") val itemSummary: String? = null,
    val facts: String? = null,
    @SerialName("kept_text_at") val keptTextAt: String? = null,
    @SerialName("kept_text_words") val keptTextWords: String? = null,
    val ground: String = "terms",
    @SerialName("ground_key") val groundKey: String = "community_rules",
    @SerialName("automated_detection") val wasFoundAutomatically: Boolean = false,
    @SerialName("automated_decision") val wasDecidedAutomatically: Boolean = false,
    @SerialName("machine_translated") val wasTranslated: Boolean = false,
    @SerialName("restriction_ends_at") val restrictionEndsAt: String? = null,
    @SerialName("ban_can_end") val banCanEnd: Boolean = false,
    @SerialName("appeal_until") val appealUntil: String? = null,
    @SerialName("can_challenge") val isWithinAppealTime: Boolean = false,
    @SerialName("can_appeal") val canAppeal: Boolean = false,
    val appeal: DecisionAppeal? = null,
    @SerialName("issued_at") val issuedAt: String? = null,
)

/** The latest appeal against a decision. @property status "open", "upheld" or "overturned". */
@Serializable
data class DecisionAppeal(
    val reference: String,
    val status: String,
    @SerialName("created_at") val createdAt: String? = null,
    val message: String? = null,
)

/**
 * One report the member sent.
 *
 * @property reason the reason they picked, in the database's word.
 * @property outcome "removed", "acted" or "no_action" once decided; never what happened to another person.
 */
@Serializable
data class SentReport(
    val reference: String,
    val reason: String,
    @SerialName("item_summary") val itemSummary: String? = null,
    @SerialName("sent_at") val sentAt: String? = null,
    @SerialName("is_decided") val isDecided: Boolean? = false,
    val outcome: String? = null,
    @SerialName("decided_at") val decidedAt: String? = null,
)

/**
 * A moderator's open question about a report the member sent. The moderator is never named.
 *
 * @property reason the reason the member picked, in the database's word.
 */
@Serializable
data class ReportQuestion(
    @SerialName("request_id") val id: String,
    @SerialName("report_reference") val reportReference: String,
    val reason: String,
    val question: String,
)

/** Both lists of the page, each the newest first. */
data class ReportsAndDecisions(val decisions: List<Decision>, val reports: List<SentReport>)

/** The answer to an appeal. */
@Serializable
private data class SentAppeal(val reference: String)

/** Reads the decisions and the reports, and sends appeals. */
class StatementRepository internal constructor(private val calls: DatabaseCalls) {
    /** Both lists, read side by side; a list that couldn't be read is a problem for the whole page. */
    suspend fun reportsAndDecisions(): DataResult<ReportsAndDecisions> = coroutineScope {
        val decisions = async { decisions() }
        val reports = async { reports() }
        when (val answer = decisions.await()) {
            is DataResult.Failure -> answer
            is DataResult.Success -> reports.await().map { ReportsAndDecisions(answer.value, it) }
        }
    }

    /** One decision, or a NotFound failure when it isn't about this member. */
    suspend fun decision(reference: String): DataResult<Decision> = when (val answer = decisions()) {
        is DataResult.Failure -> answer
        is DataResult.Success ->
            answer.value.firstOrNull { it.reference == reference }?.let { DataResult.Success(it) }
                ?: DataResult.Failure(DataProblem.NotFound)
    }

    /** One report the member sent, or a NotFound failure when it isn't theirs. */
    suspend fun report(reference: String): DataResult<SentReport> = when (val answer = reports()) {
        is DataResult.Failure -> answer
        is DataResult.Success ->
            answer.value.firstOrNull { it.reference == reference }?.let { DataResult.Success(it) }
                ?: DataResult.Failure(DataProblem.NotFound)
    }

    /** Appeals a decision. @return the appeal's own reference. */
    suspend fun appeal(decisionReference: String, explanation: String): DataResult<String> =
        calls.call(
            SubmitAppealRpc.NAME,
            SubmitAppealRpc.Args(explanation = explanation.trim(), statementReference = decisionReference),
            SubmitAppealRpc.Args.serializer(),
            SentAppeal.serializer(),
        ).map { it.reference }

    /** The questions that still wait for an answer. */
    suspend fun openQuestions(): DataResult<List<ReportQuestion>> =
        calls.call(MyReportDetailRequestsRpc.NAME, null, ListSerializer(ReportQuestion.serializer()))

    /** Answers a question, once. NotFound when it no longer waits. */
    suspend fun answerQuestion(questionId: String, answer: String): DataResult<Unit> =
        calls.call(
            AnswerReportDetailRequestRpc.NAME,
            AnswerReportDetailRequestRpc.Args(answerText = answer.trim(), targetRequestId = questionId),
            AnswerReportDetailRequestRpc.Args.serializer(),
            AnswerReportDetailRequestRpc.result,
        )

    private suspend fun reports(): DataResult<List<SentReport>> =
        calls.call(MyReportsRpc.NAME, null, ListSerializer(SentReport.serializer()))

    private suspend fun decisions(): DataResult<List<Decision>> =
        calls.call(MyStatementsRpc.NAME, null, ListSerializer(Decision.serializer()))
}
