/*
 * What the editor draws where the text holds something else, and that a tap lands in the right place
 * (S1-E16-43): footnote numbers, and a play's names and headings.
 */
package tech.ghemotoc.android.write

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.sp
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.ui.write.DrawnText
import tech.ghemotoc.ui.write.EditorInk
import tech.ghemotoc.ui.write.EditorPart
import tech.ghemotoc.ui.write.EditorText
import tech.ghemotoc.ui.write.WritingLayout

private val ink = EditorInk(17.sp, Color.Red, Color.Blue, Color.Gray, FontFamily.Default)

class DrawnTextTest {
    private fun textOf(markdown: String, layout: WritingLayout): EditorText =
        (Writer(markdown, layout).page.parts.first() as EditorPart.Field).text

    /** Each place of the text goes to the screen and comes back to a place drawn at the same spot. */
    private fun checkPlaces(text: EditorText, drawn: DrawnText) {
        var last = 0
        for (place in 0..text.text.length) {
            val shown = drawn.originalToTransformed(place)
            assertTrue(shown in last..drawn.words.length)
            assertEquals(shown, drawn.originalToTransformed(drawn.transformedToOriginal(shown)))
            last = shown
        }
        assertEquals(drawn.words.length, last)
        for (shown in 0..drawn.words.length) assertTrue(drawn.transformedToOriginal(shown) in 0..text.text.length)
    }

    @Test
    fun `footnotes show their numbers`() {
        val text = textOf("A[one](footnote:) and B[two](footnote:).", WritingLayout.Prose)
        val drawn = DrawnText(text, WritingLayout.Prose, ink, firstNote = 9)
        assertEquals("A9 and B10.", drawn.words.text)
        checkPlaces(text, drawn)
        assertEquals(text.text.length - 1, drawn.transformedToOriginal("A9 and B1".length))
    }

    @Test
    fun `a line stands right under its name and headings stand in the middle`() {
        val text = textOf("## Act 1\n\n### Scene 1\n\n*Dark.*\n\n**ANA:** No.\n\n**BO:** Yes.", WritingLayout.Play)
        val drawn = DrawnText(text, WritingLayout.Play, ink, firstNote = 1)
        assertTrue(drawn.words.text.endsWith("Dark.\n\nANA\nNo.\n\nBO\nYes."))
        assertEquals(2, drawn.words.paragraphStyles.size)
        checkPlaces(text, drawn)
    }

    @Test
    fun `a heading at the very end keeps a place to go on typing`() {
        val writer = Writer("**ANA:** No.\n\n## Act 2", WritingLayout.Play)
        writer.putAfter("Act 2")
        writer.type("\n")
        val drawn = DrawnText(writer.page.active.text, WritingLayout.Play, ink, firstNote = 1)
        checkPlaces(writer.page.active.text, drawn)
        assertEquals("\u200B", drawn.words.text.takeLast(1))
    }
}
