/*
 * Footnotes, links and pictures in the chapter editor (S1-E16-43; boards D13 and D25), each checked
 * by the text that would be saved.
 */
package tech.ghemotoc.android.write

import androidx.compose.ui.text.TextRange
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.ui.write.EditorPart
import tech.ghemotoc.ui.write.WritingLayout
import tech.ghemotoc.ui.write.isAllowedAddress

private const val PICTURE = "6f1a0f8e-1111-4222-8333-444455556666"
private const val OTHER_PICTURE = "7a1a0f8e-1111-4222-8333-444455556666"

class NotesLinksPicturesTest {
    @Test
    fun `a footnote goes after the words and is changed and removed again`() {
        val writer = Writer("Block C was new.")
        writer.select("Block C")
        assertNull(writer.page.noteHere)
        writer.page.setNote(null, "Finished in 1974,\nthe year of the lift. ")
        assertEquals("Block C[Finished in 1974, the year of the lift.](footnote:) was new.", writer.saved?.body)
        val note = writer.page.noteHere!!
        assertEquals(1, note.number)
        writer.page.setNote(note, "In 1975.")
        assertEquals("Block C[In 1975.](footnote:) was new.", writer.saved?.body)
        writer.page.removeNote(writer.page.notes.single())
        assertEquals("Block C was new.", writer.saved?.body)
    }

    @Test
    fun `footnotes are numbered through the whole chapter, the parts the app only shows too`() {
        val writer = Writer("A[one](footnote:).\n\n1. B[two](footnote:)\n\nC[three](footnote:).")
        assertEquals(listOf(1 to "one", 3 to "three"), writer.page.notes.map { it.number to it.words })
        writer.putBefore("C")
        assertEquals(3, writer.page.nextNoteNumber)
    }

    @Test
    fun `a link goes on the selected words and comes off with the cursor in it`() {
        val writer = Writer("Read the archive today.")
        writer.select("the archive")
        assertNull(writer.page.linkHere)
        writer.page.setLink("https://example.org/a")
        assertEquals("Read [the archive](https://example.org/a) today.", writer.saved?.body)
        writer.putAfter("the arch")
        assertEquals("https://example.org/a", writer.page.linkHere)
        writer.page.setLink(null)
        assertEquals("Read the archive today.", writer.saved?.body)
    }

    @Test
    fun `words typed after a link are not part of it`() {
        val writer = Writer("[archive](https://example.org/a)")
        writer.putAfter("archive")
        writer.type(" today")
        assertEquals("[archive](https://example.org/a) today", writer.saved?.body)
    }

    @Test
    fun `only addresses of pages and email open from a story`() {
        for (good in listOf("https://example.org", "http://example.org/a?b=c", "mailto:a@example.org")) assertTrue(good, isAllowedAddress(good))
        for (bad in listOf("", "https://", "example.org", "javascript:alert(1)", "https://a b", "https://a.org/)x")) assertFalse(bad, isAllowedAddress(bad))
    }

    @Test
    fun `a picture goes under the paragraph and the writer goes on under it`() {
        val writer = Writer("One.\n\nTwo.")
        writer.put(2)
        writer.page.addPicture(PICTURE, "A lift.")
        assertEquals("One.\n\n![A lift.](picture:$PICTURE)\n\nTwo.", writer.saved?.body)
        assertEquals(1, writer.page.pictureCount)
        writer.type("X")
        assertTrue(writer.saved!!.body.endsWith("XTwo."))
    }

    @Test
    fun `a picture gets other words, is replaced and is taken out`() {
        val writer = Writer("One.\n\n![A lift.](picture:$PICTURE)\n\nTwo.")
        val picture = writer.page.parts.filterIsInstance<EditorPart.Picture>().single()
        writer.page.changePicture(picture, alt = "A lift with [one] lamp.")
        assertEquals("One.\n\n![A lift with \\[one\\] lamp.](picture:$PICTURE)\n\nTwo.", writer.saved?.body)
        writer.page.changePicture(picture, id = OTHER_PICTURE, alt = "A door.")
        assertEquals("One.\n\n![A door.](picture:$OTHER_PICTURE)\n\nTwo.", writer.saved?.body)
        writer.page.removePicture(picture)
        assertEquals("One.\n\nTwo.", writer.saved?.body)
        assertEquals(TextRange(4), writer.page.active.value.selection)
    }

    @Test
    fun `a picture in a poem and in a play stays where it is`() {
        val picture = "![A lift.](picture:$PICTURE)"
        val poem = Writer("Rain  \non glass\n\n$picture\n\nnight", WritingLayout.Poem)
        poem.type("!")
        assertEquals("Rain  \non glass\n\n$picture\n\n!night", poem.saved?.body)
        val play = Writer("**ANA:** No.\n\n$picture\n\n*Dark.*", WritingLayout.Play)
        play.putAfter("Dark")
        play.type("!")
        assertEquals("**ANA:** No.\n\n$picture\n\n*Dark!.*", play.saved?.body)
    }

    @Test
    fun `the words selected before a window opened are selected again when it closes`() {
        val writer = Writer("One lift.")
        writer.select("lift")
        writer.page.holdPlace(isWriting = true)
        writer.put(0)
        writer.page.returnToText()
        assertEquals(TextRange(4, 8), writer.page.active.value.selection)
        writer.type("door")
        assertEquals("One door.", writer.saved?.body)
    }

    @Test
    fun `a place kept in words that have changed since is left alone`() {
        val writer = Writer("One lift.")
        writer.select("lift")
        writer.page.holdPlace(isWriting = false)
        writer.put(9)
        writer.type("!")
        writer.page.returnToText()
        assertEquals(TextRange(10), writer.page.active.value.selection)
    }
}
