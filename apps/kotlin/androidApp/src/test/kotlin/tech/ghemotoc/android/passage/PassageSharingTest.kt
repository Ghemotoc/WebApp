/* Whether a passage may be shared, and the link to it (S1-E16-36). */
package tech.ghemotoc.android.passage

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.passage.PassageSharing

class PassageSharingTest {
    private val database = FakeHomeDatabase()
    private val sharing = PassageSharing(CoroutineScope(Dispatchers.Unconfined), database, CommentedChapter("salt", "abcd1234"))

    @Test
    fun `nothing is shared until the database allows it`() {
        assertFalse(sharing.isAllowed.value)
        database.answers["quote_card_state"] = """{"allowed":true,"already_made":false}"""
        sharing.ask()
        assertTrue(sharing.isAllowed.value)
    }

    @Test
    fun `a writer who switched it off, or a database that can't be reached, means no Share`() {
        database.answers["quote_card_state"] = """{"allowed":false,"already_made":false}"""
        sharing.ask()
        assertFalse(sharing.isAllowed.value)
        database.problems["quote_card_state"] = DataProblem.Offline
        sharing.ask()
        assertFalse(sharing.isAllowed.value)
    }

    @Test
    fun `sharing the whole chapter is counted once, and a failure troubles nobody`() {
        database.answers["record_chapter_share"] = "true"
        sharing.chapterShared()
        assertEquals(listOf("record_chapter_share"), database.asked)
        assertEquals("""{"chapter_code":"abcd1234","story_slug":"salt"}""", database.sent["record_chapter_share"].toString())
        database.problems["record_chapter_share"] = DataProblem.Offline
        sharing.chapterShared()
    }

    @Test
    fun `the link goes to the paragraph and is counted once`() {
        database.answers["record_passage_share"] = "true"
        assertEquals("https://example.org/s/salt/abcd1234/p3", sharing.linkTo(3, "https://example.org"))
        assertEquals(listOf("record_passage_share"), database.asked)
        assertEquals("""{"chapter_code":"abcd1234","first_block":3,"last_block":3,"story_slug":"salt"}""", database.sent["record_passage_share"].toString())
    }
}
