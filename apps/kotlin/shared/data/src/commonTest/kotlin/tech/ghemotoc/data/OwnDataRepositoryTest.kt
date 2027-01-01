/*
 * Tests what a file of the member's own work is made from (S1-E16-41).
 * Who calls it: Gradle.
 * What it calls next: OwnDataRepository with prepared answers.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AtlasDownloadRpc

private const val STORY = """{"id":"s1","slug":"harbor","title":"Harbor lights","language_code":"en","completion_status":"ongoing",
    "created_at":"2026-10-17T10:00:00+00:00","first_published_at":null,"updated_at":"2026-12-20T10:00:00+00:00","deleted_at":null,"play_cast":[]}"""

/** A plan as the database sends it, with every column that may be empty left empty. */
private const val PLAN = """"story_plans":[{"story_id":"s1","logline":"","series_name":"","word_target":null,"writing_status":"drafting",
    "publishing_route":"","linked_project_label":"","linked_project_url":""}],
    "story_characters":[{"id":"ana","story_id":"s1","name":"Ana","role":"main","gender":null,"sheet":{"age":null},"custom_values":{},
        "first_appearance_chapter_id":null,"is_private":false}],
    "chapter_plans":[{"chapter_id":"c1","story_id":"s1","kind":"scene","planning_status":"done","pov_character_id":null,"pov_is_narrator":false,
        "act_id":null,"word_target":null,"world_date":"","location":"","summary":""}]"""

private const val WHOLE = """{"format":"data-export-2","user_id":"u1","made_at":"2026-12-28T10:00:00+00:00",
    "account":{"email":"ana@example.com","profile":{"handle":"ana","pen_name":null}},
    "library":[{"shelf":"saved","title":"Gone","writer":"Dan","path":null,"added_at":"2026-12-02T10:00:00+00:00"}],
    "tables":{"blocks":[{"id":"b1"}],"stories":[$STORY],$PLAN}}"""

private const val ATLAS = """{"outcome":"ok","series":{"name":"The coast"},"books":[{"id":"s1","slug":"harbor","title":"Harbor lights","language_code":"en",
    "tables":{"stories":[$STORY],$PLAN},"pictures":{"ana":{"state":"shown","bucket":"b","path":"p","alt_text":""}}}]}"""

class OwnDataRepositoryTest {
    @Test
    fun the_whole_account_keeps_the_answer_and_reads_what_a_file_prints() = runTest {
        val data = assertIs<DataResult.Success<OwnData>>(repository(WHOLE).everything()).value

        assertEquals("data-export-2", (data.whole["format"] as JsonPrimitive).content)
        assertEquals("ana", data.records.writerName, "Without a pen name the username is the byline")
        assertEquals("Harbor lights", data.records.tables.stories.single().title)
        assertNull(data.records.library.single().path)
    }

    @Test
    fun an_answer_the_app_cannot_read_is_a_problem_and_never_a_crash() = runTest {
        val answer = repository("""{"format":"data-export-9","tables":{"stories":"none"}}""").everything()

        assertEquals(DataResult.Failure(DataProblem.ServerError), answer)
    }

    @Test
    fun an_atlas_download_asks_for_the_story_and_reads_its_books() = runTest {
        val calls = FakeDatabaseCalls(ATLAS)
        val atlas = assertIs<DataResult.Success<AtlasBooks>>(OwnDataRepository(calls, FakeAccountFiles()).atlas("harbor", isWholeSeries = true)).value

        assertEquals(AtlasDownloadRpc.NAME, calls.names.single())
        assertEquals("The coast", atlas.seriesName)
        assertEquals("p", atlas.books.single().pictures.getValue("ana").path)
        assertEquals("Ana", atlas.books.single().tables.characters.single().name)
    }

    @Test
    fun an_atlas_outside_a_series_has_no_series_name() = runTest {
        val alone = ATLAS.replace("""{"name":"The coast"}""", "null")

        assertNull(assertIs<DataResult.Success<AtlasBooks>>(repository(alone).atlas("harbor", isWholeSeries = false)).value.seriesName)
    }

    @Test
    fun a_picture_that_cannot_be_read_is_left_out() = runTest {
        val files = FakeAccountFiles(pictures = mapOf("b/p" to byteArrayOf(1, 2)))
        val ownData = OwnDataRepository(FakeDatabaseCalls(), files)

        assertContentEquals(byteArrayOf(1, 2), ownData.picture("b", "p"))
        assertNull(ownData.picture("b", "gone"))
    }

    private fun repository(answer: String) = OwnDataRepository(FakeDatabaseCalls(answer), FakeAccountFiles())
}
