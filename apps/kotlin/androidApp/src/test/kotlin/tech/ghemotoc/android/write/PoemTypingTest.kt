/*
 * The buttons of a poem (S1-E16-43; board D15), each checked by the text that would be saved.
 */
package tech.ghemotoc.android.write

import androidx.compose.ui.text.TextRange
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.ui.write.WritingLayout

class PoemTypingTest {
    private val step = "\u00A0".repeat(4)

    @Test
    fun `Indent and Outdent move the line by one step and never past the edge`() {
        val writer = Writer("Rain  \non glass", WritingLayout.Poem)
        writer.putBefore("glass")
        writer.page.indent(isFurtherIn = true)
        assertEquals("Rain  \n${step}on glass", writer.saved?.body)
        repeat(6) { writer.page.indent(isFurtherIn = true) }
        assertEquals("Rain  \n${step.repeat(4)}on glass", writer.saved?.body)
        repeat(6) { writer.page.indent(isFurtherIn = false) }
        assertEquals("Rain  \non glass", writer.saved?.body)
    }

    @Test
    fun `Stanza ends the stanza at the cursor`() {
        val writer = Writer("Rain  \non glass  \nnight", WritingLayout.Poem)
        writer.putAfter("on glass")
        writer.page.addStanzaBreak()
        assertEquals("Rain  \non glass\n\nnight", writer.saved?.body)
        writer.type("X")
        assertTrue(writer.saved!!.body.endsWith("Xnight"))
        assertFalse(writer.page.isInList)
        assertNull(writer.page.typedName)
        assertEquals(TextRange(writer.text.indexOf("night")), writer.page.active.value.selection)
    }
}
