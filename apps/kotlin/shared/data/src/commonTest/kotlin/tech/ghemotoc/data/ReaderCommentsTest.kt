/*
 * Checks the question sent for the comments on a writer's chapters and how the answer is read
 * (S1-E16-102).
 * Who calls it: ./gradlew :shared:data:jvmTest.
 * What it calls next: ReaderCommentsRepository with prepared answers.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue

private const val ONE_COMMENT = """{"stories":[{"slug":"tides","title":"Tides"}],"has_more":true,"comments":[
    {"id":"c1","display_name":"Ana","handle":"ana","story_slug":"tides","story_title":"Tides",
    "chapter_code":"x1","chapter_position":2,"body":"Lovely","is_shortened":false,
    "created_at":"2026-12-01T10:00:00+00:00"}]}"""

class ReaderCommentsTest {
    @Test
    fun theFirstPageSendsNoChoiceAndReadsTheComments() = runTest {
        val calls = FakeDatabaseCalls(ONE_COMMENT)
        val answer = ReaderCommentsRepository(calls).page(after = null, storySlug = null)
        val page = assertIs<DataResult.Success<ReaderCommentsPage>>(answer).value
        assertEquals("Lovely", page.comments.single().body)
        assertEquals("Tides", page.stories.single().title)
        assertTrue(page.hasMore)
        assertTrue(calls.sentArgs.single().orEmpty().isEmpty())
    }

    @Test
    fun olderCommentsStartAfterTheLastOneShownInTheStoryPicked() = runTest {
        val calls = FakeDatabaseCalls(ONE_COMMENT)
        val repository = ReaderCommentsRepository(calls)
        val first = assertIs<DataResult.Success<ReaderCommentsPage>>(repository.page(null, null)).value
        repository.page(first.comments.last(), "tides")
        assertEquals(
            mapOf(
                "older_than" to JsonPrimitive("2026-12-01T10:00:00+00:00"),
                "older_than_id" to JsonPrimitive("c1"),
                "only_story_slug" to JsonPrimitive("tides"),
            ),
            calls.sentArgs.last()?.toMap(),
        )
    }
}
