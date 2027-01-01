/*
 * Bulleted lists in the chapter editor (S1-E16-43), each checked by the text that would be saved.
 */
package tech.ghemotoc.android.write

import androidx.compose.ui.text.TextRange
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ListTypingTest {
    @Test
    fun `the List button makes items of the selected paragraphs and paragraphs of the items`() {
        val writer = Writer("One.\n\nTwo.\n\nThree.")
        writer.put(1, 8)
        writer.page.toggleList()
        assertEquals("- One.\n- Two.\n\nThree.", writer.saved?.body)
        writer.put(1, 12)
        writer.page.toggleList()
        assertEquals("One.\n\nTwo.\n\nThree.", writer.saved?.body)
    }

    @Test
    fun `Enter in a list starts the next item and Enter again ends the list`() {
        val writer = Writer()
        writer.page.toggleList()
        assertTrue(writer.page.isInList)
        writer.type("Salt\nPlums\n\nThen cook.")
        assertEquals("- Salt\n- Plums\n\nThen cook.", writer.saved?.body)
        assertFalse(writer.page.isInList)
    }

    @Test
    fun `Backspace at the start of an item takes the whole bullet`() {
        val writer = Writer("- Salt\n- Plums")
        writer.putBefore("Plums")
        writer.backspace()
        assertEquals("- SaltPlums", writer.saved?.body)
        writer.putBefore("Salt")
        writer.backspace()
        assertEquals("SaltPlums", writer.saved?.body)
    }

    @Test
    fun `joining a list with the words under it keeps no bullet inside a line`() {
        val writer = Writer("- Salt\n\nAfter.")
        writer.putBefore("After")
        writer.backspace()
        assertEquals("- SaltAfter.", writer.saved?.body)
        val other = Writer("Before.\n\n- Salt\n- Plums")
        other.select("ore.\n\n•\u00A0Sa")
        other.backspace()
        assertEquals("Beflt\n\n- Plums", other.saved?.body)
    }

    @Test
    fun `lines pasted into an item become items`() {
        val writer = Writer("- Salt")
        writer.putAfter("Salt")
        writer.insert("\nPlums\nFlour")
        assertEquals("- Salt\n- Plums\n- Flour", writer.saved?.body)
    }

    @Test
    fun `the cursor never stands inside a bullet but a selection may hold it`() {
        val writer = Writer("- Salt\n- Plums")
        writer.put(1)
        assertEquals(TextRange(2), writer.page.active.value.selection)
        writer.put(0, writer.text.length)
        writer.backspace()
        assertEquals("", writer.saved?.body)
    }
}
