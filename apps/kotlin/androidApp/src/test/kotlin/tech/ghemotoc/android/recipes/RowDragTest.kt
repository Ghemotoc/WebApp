/*
 * Dragging a row by its handle and cutting a text at its limit (S1-E16-44).
 */
package tech.ghemotoc.android.recipes

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import tech.ghemotoc.ui.recipes.RowDrag
import tech.ghemotoc.ui.recipes.cutTo
import tech.ghemotoc.ui.recipes.plainParagraphs

class RowDragTest {
    private val rows = mutableListOf("flour", "salt", "water")
    private val drag = RowDrag { index, by -> rows.add(index + by, rows.removeAt(index)) }.apply {
        measured(0, 100)
        measured(1, 60)
        measured(2, 100)
    }

    @Test
    fun `a row changes places once the finger has passed half of its neighbor`() {
        drag.start(0)
        drag.move(30f, rows.size)
        assertEquals(listOf("flour", "salt", "water"), rows)
        drag.move(1f, rows.size)
        assertEquals(listOf("salt", "flour", "water"), rows)
        assertEquals(1, drag.row)
        // The row stays under the finger: 31 down, and its place went 60 down.
        assertEquals(-29f, drag.distance)
    }

    @Test
    fun `one long pull passes several rows, and the way back undoes it`() {
        drag.start(0)
        drag.move(150f, rows.size)
        assertEquals(listOf("salt", "water", "flour"), rows)
        drag.move(-150f, rows.size)
        assertEquals(listOf("flour", "salt", "water"), rows)
        assertEquals(0f, drag.distance)
    }

    @Test
    fun `nothing goes past the ends, and letting go puts the row down`() {
        drag.start(2)
        drag.move(500f, rows.size)
        assertEquals(listOf("flour", "salt", "water"), rows)
        drag.end()
        assertNull(drag.row)
        assertEquals(0f, drag.distance)
        drag.move(-500f, rows.size)
        assertEquals(listOf("flour", "salt", "water"), rows)
    }

    @Test
    fun `a text stops at its limit and never in the middle of an emoji`() {
        assertEquals("abc", cutTo("abcd", 3))
        assertEquals("ab", cutTo("ab🍞", 3))
        assertEquals("a🍞", cutTo("a🍞b", 3))
    }

    @Test
    fun `paragraphs keep every word and lose their look`() {
        val chapter = "## Dough\n\n**Mix** it[Slowly.](footnote:).\n\n> Said Ana.\n\n* * *\n\n1. salt\n2. water"
        assertEquals("Dough\n\nMix it (Slowly.).\n\nSaid Ana.\n\nsalt\n\nwater", plainParagraphs(chapter))
    }
}
