/* What a writer types in the Atlas and in Series becomes what the database keeps (S1-E16-28). */
package tech.ghemotoc.android.atlas

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.atlas.firstLineOf
import tech.ghemotoc.ui.atlas.kindOfNew
import tech.ghemotoc.ui.atlas.tagsFrom
import tech.ghemotoc.ui.series.moved

class AtlasTypingTest {
    @Test
    fun `tags are separated by commas, without empty or repeated ones`() {
        assertEquals(listOf("stairs", "night shift"), tagsFrom(" stairs, night shift,, stairs ,"))
        assertEquals(emptyList(), tagsFrom("  "))
    }

    @Test
    fun `a note that ends with a question mark is a question, another one an idea`() {
        assertEquals("question", kindOfNew("Who turned the light off? "))
        assertEquals("idea", kindOfNew("Who? Nobody."))
    }

    @Test
    fun `an entry's row shows its first line without marks`() {
        assertEquals("The Fourth floor is loud.", firstLineOf("\n\n## The [[Fourth floor]] is **loud**.\n\nMore."))
        assertNull(firstLineOf(" \n "))
    }

    @Test
    fun `a book moves one place and stops at either end`() {
        val books = listOf("one", "two", "three")
        assertEquals(listOf("two", "one", "three"), moved(books, "two", isEarlier = true))
        assertEquals(listOf("one", "three", "two"), moved(books, "two", isEarlier = false))
        assertEquals(books, moved(books, "one", isEarlier = true))
        assertEquals(books, moved(books, "three", isEarlier = false))
        assertEquals(books, moved(books, "missing", isEarlier = false))
    }
}
