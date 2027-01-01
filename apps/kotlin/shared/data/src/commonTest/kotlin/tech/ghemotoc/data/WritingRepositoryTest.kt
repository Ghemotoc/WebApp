/*
 * Tests the list of the member's own stories, and why writing is off (S1-E16-13).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer

/** Answers every table read with the same rows. */
private class OneTable(private val rows: String) : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(DataJson.decodeFromString(ListSerializer(row), rows))

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)
}

private const val STORIES = """[
  {"slug":"old","title":"Old","created_at":"2026-10-01T00:00:00Z","chapters":[]},
  {"slug":"lift","title":"Under the Lift","created_at":"2026-09-01T00:00:00Z","categories":{"slug":"fantasy"},
   "chapters":[
     {"code":"c2","position":2,"draft_title":"Two","status":"draft","draft_saved_at":"2026-12-20T10:00:00Z"},
     {"code":"c1","position":1,"published_title":"One","status":"published","draft_saved_at":"2026-12-21T10:00:00Z"},
     {"code":"c3","position":3,"status":"draft","updated_at":"2026-12-19T10:00:00Z"},
     {"code":"c4","position":4,"status":"draft","draft_saved_at":"2026-12-22T10:00:00Z","deleted_at":"2026-12-22T11:00:00Z"}]},
  {"slug":"gone","title":"Gone","created_at":"2026-12-22T00:00:00Z","deleted_at":"2026-12-22T01:00:00Z"},
  {"slug":"lift-ro","title":"Sub lift","created_at":"2026-12-22T00:00:00Z","edition_of_story_id":"x"}]"""

class WritingRepositoryTest {
    private suspend fun stories() =
        assertIs<DataResult.Success<List<MyStory>>>(WritingRepository(FakeDatabaseCalls(), OneTable(STORIES)).stories()).value

    @Test
    fun theStoryWorkedOnLastComesFirstWithoutDeletedOnesOrTranslations() = runTest {
        assertEquals(listOf("lift", "old"), stories().map { it.slug })
    }

    @Test
    fun aStorysChaptersAreInReadingOrderAndItsNewestDraftIsKnown() = runTest {
        val lift = stories().first()
        assertEquals(listOf("One", "Two", ""), lift.chapters.map { it.title })
        assertEquals("c2", lift.latestDraft?.code)
        assertEquals(ChapterStage.Published, lift.chapters.first().stage)
        assertNull(stories().last().latestDraft)
    }

    @Test
    fun aPrologueDoesNotCountInTheNumbersOfTheChapters() = runTest {
        val rows = """[{"slug":"s","title":"S","chapters":[
          {"code":"p","position":1,"kind":"prologue"},{"code":"a","position":2},{"code":"b","position":3}]}]"""
        val story = assertIs<DataResult.Success<List<MyStory>>>(
            WritingRepository(FakeDatabaseCalls(), OneTable(rows)).stories(),
        ).value.single()
        assertEquals(listOf(1, 1, 2), story.chapters.map { story.numberOf(it) })
        val open = """[{"code":"b","position":3,"stories":{"slug":"s","title":"S","chapters":[
          {"position":1,"kind":"prologue"},{"position":2},{"position":2,"deleted_at":"2026-12-22T01:00:00Z"},{"position":3}]}}]"""
        val chapter = assertIs<DataResult.Success<SavedChapter>>(
            WritingRepository(FakeDatabaseCalls(), OneTable(open)).chapter("b"),
        ).value
        assertEquals(2, chapter.place.number)
    }

    @Test
    fun aNewChapterGivesItsCodeOrSaysWhyNot() = runTest {
        suspend fun answer(json: String) =
            WritingRepository(FakeDatabaseCalls(json), OneTable("[]")).createChapter("lift")
        assertEquals(DataResult.Success("abc"), answer("""{"outcome":"ok","code":"abc","position":5}"""))
        assertEquals(DataResult.Failure(DataProblem.NotAllowed), answer("""{"outcome":"not_active"}"""))
        assertEquals(DataResult.Failure(DataProblem.NotFound), answer("""{"outcome":"not_found"}"""))
    }
}

class WriteAccessTest {
    private val allowed = mapOf(
        "my_finish_account" to """{"needs_birth_date":false,"needs_email":false}""",
        "my_sanctions" to """[{"kind":"warning","starts_at":"2026-12-01T00:00:00Z"}]""",
        "my_app_access" to "\"member\"",
        "my_waitlist" to """{"on_list":false,"waiting":false}""",
        "my_age_check" to """{"needs_check":false}""",
        "my_parental_consent" to """{"needs_consent":false}""",
        "my_legal_documents_to_accept" to "[]",
    )

    private suspend fun reason(vararg changed: Pair<String, String>, handle: String = "\"lia\"") =
        WriteAccessRepository(DatabaseByName(allowed + changed), OneTable("""[{"handle":$handle}]""")).reason()

    @Test
    fun aMemberInGoodStandingCanWrite() = runTest { assertNull(reason()) }

    @Test
    fun eachReasonIsTold() = runTest {
        assertEquals(WritingOff.ReadOnlyAccount, reason("my_app_access" to "\"website_only\""))
        assertEquals(WritingOff.OnWaitingList, reason("my_waitlist" to """{"waiting":true}"""))
        assertEquals(WritingOff.AccountUnfinished, reason("my_finish_account" to """{"needs_birth_date":true}"""))
        assertEquals(WritingOff.AgeCheckNeeded, reason("my_age_check" to """{"needs_check":true}"""))
        assertEquals(WritingOff.UsernameMissing, reason(handle = "null"))
        assertEquals(
            WritingOff.Suspended("2027-01-01T00:00:00Z"),
            reason("my_sanctions" to """[{"kind":"suspension","ends_at":"2027-01-01T00:00:00Z"}]"""),
        )
    }

    @Test
    fun newTermsAreAskedAfterEveryOtherStep() = runTest {
        val terms = "my_legal_documents_to_accept" to """[{"document_slug":"terms","version_label":"1.7","change_summary":"New wording."}]"""
        assertEquals(WritingOff.TermsToAccept(listOf(LegalUpdate("terms", "1.7", "New wording."))), reason(terms))
        assertEquals(WritingOff.AgeCheckNeeded, reason(terms, "my_age_check" to """{"needs_check":true}"""))
    }

    @Test
    fun aParentsAgreementStopsWritingOnlyAfterTheTimeToGiveIt() = runTest {
        assertEquals(WritingOff.ParentNeeded, reason("my_parental_consent" to """{"needs_consent":true}"""))
        assertNull(reason("my_parental_consent" to """{"needs_consent":true,"grace_until":"2027-01-01T00:00:00Z"}"""))
    }

    @Test
    fun withoutAnAnswerNothingIsClaimed() = runTest {
        assertNull(WriteAccessRepository(FakeDatabaseCalls(problem = DataProblem.Offline), UnavailableTableReads).reason())
    }
}
