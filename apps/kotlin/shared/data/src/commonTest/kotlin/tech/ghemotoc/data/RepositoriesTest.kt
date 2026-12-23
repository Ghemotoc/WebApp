package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.ReportReason
import tech.ghemotoc.core.database.ReportableType
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs

class RepositoriesTest {
    @Test
    fun aReportCallsReportItemAndReturnsItsReceipt() = runTest {
        val calls = FakeDatabaseCalls("""[{"report_reference":"R-1","received_at":"2026-12-18T21:00:00Z"}]""")
        val answer = ReportRepository(calls).report(ReportableType.STORY, "story-id", ReportReason.HARASSMENT, "  ")

        assertEquals(listOf("report_item"), calls.names)
        val sent = calls.sentArgs.single()!!
        assertEquals("story", sent.getValue("item_type").jsonPrimitive.content)
        assertEquals("harassment", sent.getValue("reason").jsonPrimitive.content)
        // Blank details are left out, so the database keeps its own default.
        assertFalse(sent.containsKey("details"))
        assertEquals(DataResult.Success(ReportReceipt("R-1", "2026-12-18T21:00:00Z")), answer)
    }

    @Test
    fun aReportWithNoRowBackIsAProblem() = runTest {
        val answer = ReportRepository(FakeDatabaseCalls("[]")).report(ReportableType.COMMENT, "c", ReportReason.INSULTS)
        assertEquals(DataResult.Failure(DataProblem.Unknown), answer)
    }

    @Test
    fun aCopiedWorkReportCarriesOnlyTheFilledFields() = runTest {
        val calls = FakeDatabaseCalls("""[{"report_reference":"R-2","received_at":null}]""")
        val source = CopiedWork(title = "  Baltagul ", reportedPassage = "x".repeat(5000))
        val reason = ReportReason.COPIED_PUBLISHED_WORK
        val answer = ReportRepository(calls).report(ReportableType.CHAPTER, "c", reason, copiedWork = source)

        val sent = calls.sentArgs.single()!!.getValue("copy_details").jsonObject
        assertEquals(setOf("sourceTitle", "reportedPassage"), sent.keys)
        assertEquals("Baltagul", sent.getValue("sourceTitle").jsonPrimitive.content)
        assertEquals(4000, sent.getValue("reportedPassage").jsonPrimitive.content.length)
        assertEquals(DataResult.Success(ReportReceipt("R-2", "")), answer)
    }

    @Test
    fun anotherReasonNeverCarriesASource() = runTest {
        val calls = FakeDatabaseCalls("[]")
        val source = CopiedWork(title = "Baltagul")
        ReportRepository(calls).report(ReportableType.CHAPTER, "c", ReportReason.INSULTS, copiedWork = source)
        assertFalse(calls.sentArgs.single()!!.containsKey("copy_details"))
    }

    @Test
    fun aBlockSendsTheUsernameAndChoice() = runTest {
        val calls = FakeDatabaseCalls("""{"blocked":true}""")
        val answer = BlockRepository(calls).setBlock("inkwolf", shouldBlock = true)

        assertEquals(listOf("set_block"), calls.names)
        assertEquals("inkwolf", calls.sentArgs.single()!!.getValue("target_handle").jsonPrimitive.content)
        assertIs<DataResult.Success<Unit>>(answer)
    }

    @Test
    fun aStoryHiddenFromTheReaderIsNotFound() = runTest {
        // get_story_page answers null when the story is missing or its rating hides it.
        val answer = StoryRepository(FakeDatabaseCalls("null")).storyPage("under-the-lift")
        assertEquals(DataResult.Failure(DataProblem.NotFound), answer)
    }

    @Test
    fun aFailedCallKeepsItsProblem() = runTest {
        val answer = StoryRepository(FakeDatabaseCalls(problem = DataProblem.Offline)).chapter("s", "1")
        assertEquals(DataResult.Failure(DataProblem.Offline), answer)
    }
}
