/* Several Bibles or anthems on a mixed shelf count as one (S1-E16-39; the website's oneOfAKind.test.ts). */
package tech.ghemotoc.android.stories

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListAnswer
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.StoryWriterAnswer
import tech.ghemotoc.ui.stories.oneOfAKind
import tech.ghemotoc.ui.stories.shelfOf

class OneOfAKindTest {
    /** A listed story; [flag] is the country of an anthem. */
    private fun story(title: String, flag: String? = null): StoryCardAnswer {
        val classic = flag?.let { JsonObject(mapOf("anthem_flag" to JsonPrimitive(it))) }
        return StoryCardAnswer(id = title, slug = title, title = title, writer = StoryWriterAnswer("ghemotoc", "ghemotoc", classic))
    }

    private fun titles(vararg stories: StoryCardAnswer) = oneOfAKind(stories.toList()).map { it.title }

    @Test
    fun `the first Bible stays, in any language and in parts`() {
        val shown = titles(story("The Holy Bible"), story("Moby Dick"), story("Biblia"), story("Nya Testamentet"))
        assertEquals(listOf("The Holy Bible", "Moby Dick"), shown)
    }

    @Test
    fun `the first anthem stays`() {
        assertEquals(listOf("Deșteaptă-te, române!"), titles(story("Deșteaptă-te, române!", "RO"), story("Du gamla, du fria", "SE")))
    }

    @Test
    fun `a word that only starts like a Bible is a work of its own`() {
        assertEquals(2, titles(story("Biblia"), story("A Bibliography")).size)
    }

    @Test
    fun `Completed shows one Bible, a tag's list shows them all, and five Bibles are too few for a shelf`() {
        val bibles = StoryListAnswer(total = 5, stories = (1..5).map { story("Biblia $it") })
        val completed = shelfOf(StoryListRequest(StoryListKind.Completed), bibles)
        assertEquals(1, completed.stories.size)
        assertTrue(completed.isTooSmall)
        assertEquals(5, shelfOf(StoryListRequest(StoryListKind.Tag, "bible"), bibles).stories.size)
    }
}
