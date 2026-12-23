/*
 * The steps of a report, and what each refusal turns into (APPS-HUB-2).
 * Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.reporting

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.CopiedWork
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.ReportRepository
import tech.ghemotoc.ui.reporting.REPORT_DETAILS_MAX_LENGTH
import tech.ghemotoc.ui.reporting.ReportFailure
import tech.ghemotoc.ui.reporting.ReportFlow
import tech.ghemotoc.ui.reporting.ReportState
import tech.ghemotoc.ui.reporting.ReportStep
import tech.ghemotoc.ui.reporting.ReportedItem

/** Answers every report with a receipt, or with [problem]; waits for [gate] when there is one. */
private class FakeReportDatabase : DatabaseCalls {
    val sent = mutableListOf<JsonObject>()
    var problem: DataProblem? = null
    var gate: CompletableDeferred<Unit>? = null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        sent.add(checkNotNull(args))
        gate?.await()
        problem?.let { return DataResult.Failure(it) }
        val receipt = """[{"report_reference":"R-2026-1182","received_at":"2026-12-22T22:40:00+00:00"}]"""
        return DataResult.Success(DataJson.decodeFromString(result, receipt))
    }
}

class ReportFlowTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeReportDatabase()
    private val flow = ReportFlow(scope, ReportRepository(database))
    private val story = ReportedItem(ReportableType.STORY, reference = "id-salt", label = "The Salt Mine Choir")

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `nothing is sent before a reason is picked`() {
        flow.send(story)
        assertEquals(ReportFailure.ReasonMissing, flow.state.value.failure)
        assertEquals(emptyList(), database.sent)
        flow.pickReason(ReportReason.SPAM)
        assertNull(flow.state.value.failure)
    }

    @Test
    fun `copied text asks where it comes from before it is sent`() {
        flow.pickReason(ReportReason.COPIED_PUBLISHED_WORK)
        flow.send(story)
        assertEquals(ReportStep.CopiedText, flow.state.value.step)
        assertEquals(emptyList(), database.sent)
        flow.writeCopiedWork(CopiedWork(title = "Moby Dick"))
        flow.send(story)
        assertEquals("copied_published_work", database.sent.single().getValue("reason").jsonPrimitive.content)
        assertIs<ReportStep.Sent>(flow.state.value.step)
    }

    @Test
    fun `a report carries the reason and the details and ends with its reference`() {
        flow.pickReason(ReportReason.SPAM)
        flow.writeDetails("The same advert in every chapter")
        flow.send(story)
        val report = database.sent.single()
        assertEquals("id-salt", report.getValue("item_reference").jsonPrimitive.content)
        assertEquals("spam", report.getValue("reason").jsonPrimitive.content)
        assertEquals("The same advert in every chapter", report.getValue("details").jsonPrimitive.content)
        assertEquals("R-2026-1182", assertIs<ReportStep.Sent>(flow.state.value.step).receipt.reportReference)
    }

    @Test
    fun `a double tap sends one report`() {
        val gate = CompletableDeferred<Unit>().also { database.gate = it }
        flow.pickReason(ReportReason.HATE)
        flow.send(story)
        flow.send(story)
        gate.complete(Unit)
        assertEquals(1, database.sent.size)
        assertIs<ReportStep.Sent>(flow.state.value.step)
    }

    @Test
    fun `nothing changes under a report on its way`() {
        val gate = CompletableDeferred<Unit>().also { database.gate = it }
        flow.pickReason(ReportReason.HATE)
        flow.send(story)
        flow.writeDetails("late words")
        flow.pickReason(ReportReason.SPAM)
        assertEquals("", flow.state.value.details)
        assertEquals(ReportReason.HATE, flow.state.value.reason)
        gate.complete(Unit)
    }

    @Test
    fun `details that are too long stay on the phone`() {
        flow.pickReason(ReportReason.OTHER)
        flow.writeDetails("a".repeat(REPORT_DETAILS_MAX_LENGTH + 1))
        flow.send(story)
        assertEquals(ReportFailure.DetailsTooLong, flow.state.value.failure)
        assertEquals(emptyList(), database.sent)
    }

    @Test
    fun `each problem gets the words that help`() {
        val expected = mapOf(
            DataProblem.NotAllowed to ReportFailure.SignedOut,
            DataProblem.Refused to ReportFailure.Refused,
            DataProblem.TooMany to ReportFailure.TooMany,
            DataProblem.Paused to ReportFailure.Paused,
            DataProblem.Offline to ReportFailure.Unreachable,
        )
        flow.pickReason(ReportReason.INSULTS)
        flow.writeDetails("kept")
        expected.forEach { (problem, failure) ->
            database.problem = problem
            flow.send(story)
            assertEquals(failure, flow.state.value.failure)
            assertEquals("kept", flow.state.value.details)
            assertFalse(flow.state.value.isSending)
        }
    }

    @Test
    fun `going back keeps the details and forgets the problem`() {
        database.problem = DataProblem.Offline
        flow.pickReason(ReportReason.COPIED_PUBLISHED_WORK)
        flow.writeDetails("kept")
        flow.send(story)
        flow.send(story)
        assertEquals(ReportFailure.Unreachable, flow.state.value.failure)
        flow.backToForm()
        assertEquals(ReportStep.Form, flow.state.value.step)
        assertEquals(ReportReason.COPIED_PUBLISHED_WORK, flow.state.value.reason)
        assertEquals("kept", flow.state.value.details)
        assertNull(flow.state.value.failure)
    }

    @Test
    fun `a sheet swiped away keeps an unfinished report and forgets a sent one`() {
        flow.pickReason(ReportReason.SPAM)
        flow.writeDetails("kept")
        flow.close()
        assertEquals("kept", flow.state.value.details)
        flow.send(story)
        flow.close()
        assertEquals(ReportState(), flow.state.value)
    }
}
