/*
 * Typing a play (S1-E16-43; board D14), each step checked by the text that would be saved.
 */
package tech.ghemotoc.android.write

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.ui.write.ChapterEditorState
import tech.ghemotoc.ui.write.FieldStart
import tech.ghemotoc.ui.write.ParagraphKind
import tech.ghemotoc.ui.write.WritingLayout
import tech.ghemotoc.ui.write.namesToOffer
import tech.ghemotoc.ui.write.newNameIn

class PlayTypingTest {
    private val play = "**ANA:** You said it was broken.\n\n**MR IORDACHE:** I said it was waiting."

    @Test
    fun `a play is typed with Enter alone, a name, its line, the next name`() {
        val writer = Writer(layout = WritingLayout.Play)
        writer.type("ANA\nYou said it was broken.\nMR IORDACHE\nI said it was waiting.")
        assertEquals(play, writer.saved?.body)
    }

    @Test
    fun `a colon after a name goes on to the line`() {
        val writer = Writer(layout = WritingLayout.Play)
        writer.type("ANA:")
        assertEquals(ParagraphKind.Line, writer.page.playKind)
        writer.type("Look: a lift.")
        assertEquals("**ANA:** Look: a lift.", writer.saved?.body)
    }

    @Test
    fun `Enter on an empty name makes a stage direction`() {
        val writer = Writer(layout = WritingLayout.Play)
        writer.type("ANA\nNo.\n\nShe leaves.")
        assertEquals("**ANA:** No.\n\n*She leaves.*", writer.saved?.body)
    }

    @Test
    fun `Scene and Direction change the paragraph at the cursor`() {
        val writer = Writer("Scene 1", WritingLayout.Play)
        writer.put(3)
        writer.page.setPlayKind(ParagraphKind.Heading)
        assertEquals("## Scene 1", writer.saved?.body)
        writer.page.setPlayKind(ParagraphKind.Direction)
        assertEquals("*Scene 1*", writer.saved?.body)
    }

    @Test
    fun `Name goes from a line back to who says it`() {
        val writer = Writer(play, WritingLayout.Play)
        writer.putAfter("broken.")
        writer.page.setPlayKind(ParagraphKind.Name)
        assertEquals("ANA", writer.page.typedName)
        writer.page.setPlayKind(ParagraphKind.Line)
        assertEquals(ParagraphKind.Line, writer.page.playKind)
        assertNull(writer.page.typedName)
    }

    @Test
    fun `a name of the cast is put in and the cursor goes to the line`() {
        val writer = Writer(layout = WritingLayout.Play)
        writer.type("Bu")
        assertEquals("Bu", writer.page.typedName)
        writer.page.putName("Bunica")
        writer.type("Close the door.")
        assertEquals("**Bunica:** Close the door.", writer.saved?.body)
    }

    @Test
    fun `Enter inside a line gives the rest to the next speaker`() {
        val writer = Writer("**ANA:** Yes. No.", WritingLayout.Play)
        writer.putAfter("Yes.")
        writer.type("\nBUNICA")
        assertEquals("**ANA:** Yes.\n\n**BUNICA:** No.", writer.saved?.body)
    }

    @Test
    fun `Backspace at the start of a line goes back to the name`() {
        val writer = Writer(play, WritingLayout.Play)
        writer.putBefore("You said")
        writer.backspace()
        assertEquals("ANA", writer.page.typedName)
        assertNull(writer.saved)
    }

    @Test
    fun `a new name for a character changes each of its lines`() {
        val writer = Writer("$play\n\n**Ana:** Oh.", WritingLayout.Play)
        assertEquals(2, writer.page.renameCharacter("ANA", "MARA"))
        assertTrue(writer.saved!!.body.startsWith("**MARA:** You"))
        assertTrue(writer.saved!!.body.endsWith("**MARA:** Oh."))
    }

    @Test
    fun `typing Ana and going to another place forgets the kind picked for an empty paragraph`() {
        val writer = Writer(layout = WritingLayout.Play)
        writer.page.setPlayKind(ParagraphKind.Direction)
        writer.type("Dark.\n")
        assertEquals(ParagraphKind.Name, writer.page.playKind)
        assertFalse(writer.saved!!.body.contains("**"))
    }

    @Test
    fun `a name put in after a line starts the next speech under it`() {
        val writer = Writer("**ANA:** Yes.", WritingLayout.Play)
        writer.putAfter("Yes.")
        writer.page.putName("BUNICA")
        writer.type("No.")
        assertEquals("**ANA:** Yes.\n\n**BUNICA:** No.", writer.saved?.body)
    }

    @Test
    fun `the names that begin with the typed letters come first, then the ones with a later word that does`() {
        val cast = listOf("Mrs. Pop", "Dan", "Paul", "The porter")
        assertEquals(cast, namesToOffer(cast, typed = null))
        assertEquals(listOf("Paul", "Mrs. Pop", "The porter"), namesToOffer(cast, "p"))
        assertEquals(emptyList<String>(), namesToOffer(cast, "x"))
    }

    @Test
    fun `at most eight names of a long cast stand over the keyboard`() {
        val cast = (1..12).map { "Guest $it" }
        assertEquals(8, namesToOffer(cast, typed = "").size)
        assertEquals(6, namesToOffer(cast, "guest").size)
    }

    @Test
    fun `only a name that isn't in the cast yet and is at most 40 letters can join it`() {
        val cast = listOf("Dan")
        assertEquals("Paul", newNameIn(cast, " Paul "))
        assertNull(newNameIn(cast, "dan"))
        assertNull(newNameIn(cast, " "))
        assertNull(newNameIn(cast, typed = null))
        assertNull(newNameIn(cast, "a".repeat(41)))
    }

    @Test
    fun `an empty paragraph of a translated play starts as the kind it has in the original`() {
        val start = FieldStart(kind = ParagraphKind.Direction)
        val page = ChapterEditorState(ChapterWords("", ""), WritingLayout.Play, start) { }
        assertEquals(ParagraphKind.Direction, page.playKind)
    }
}
