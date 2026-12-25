/*
 * Typing in the chapter editor (S1-E16-13): Enter, Backspace, pasting, bold, italic and the scene
 * break, each checked by the text that would be saved.
 */
package tech.ghemotoc.android.write

import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.ui.write.ChapterEditorState
import tech.ghemotoc.ui.write.EditorPart
import tech.ghemotoc.ui.write.Emphasis

/** A writer at the keyboard. */
private class Writer(body: String = "", isPoem: Boolean = false, title: String = "") {
    var saved: ChapterWords? = null
    val page = ChapterEditorState(ChapterWords(title, body), isPoem) { saved = it }
    val text: String get() = page.active.value.text

    fun put(start: Int, end: Int = start) = page.type(page.active, page.active.value.copy(selection = TextRange(start, end)))

    /** Types one key at a time, over the selection. */
    fun type(words: String) = words.forEach { insert(it.toString()) }

    /** Puts [words] in at once, as pasting does. */
    fun insert(words: String) {
        val now = page.active.value
        val new = now.text.replaceRange(now.selection.min, now.selection.max, words)
        page.type(page.active, TextFieldValue(new, TextRange(now.selection.min + words.length)))
    }

    fun backspace() {
        val now = page.active.value
        val start = if (now.selection.collapsed) now.selection.min - 1 else now.selection.min
        page.type(page.active, TextFieldValue(now.text.removeRange(start, now.selection.max), TextRange(start)))
    }
}

class ChapterEditorStateTest {
    @Test
    fun `opening a chapter saves nothing`() {
        val writer = Writer("One.\n\nTwo.")
        writer.put(3)
        assertEquals(null, writer.saved)
    }

    @Test
    fun `a new title leaves the text exactly as it was stored`() {
        val writer = Writer("One.\n* a list\n* of two")
        writer.page.typeTitle("The night\nporter")
        assertEquals(ChapterWords("The night porter", "One.\n* a list\n* of two"), writer.saved)
    }

    @Test
    fun `Enter starts a new paragraph in prose`() {
        val writer = Writer()
        writer.type("One.\nTwo.")
        assertEquals("One.\n\nTwo.", writer.saved?.body)
    }

    @Test
    fun `Enter twice makes no emptier page`() {
        val writer = Writer()
        writer.type("One.\n\n\nTwo.")
        assertEquals("One.\n\nTwo.", writer.text)
    }

    @Test
    fun `Backspace at the start of a paragraph joins it to the one before`() {
        val writer = Writer("One.\n\nTwo.")
        writer.put(6)
        writer.backspace()
        assertEquals("One.Two.", writer.saved?.body)
        assertEquals(TextRange(4), writer.page.active.value.selection)
    }

    @Test
    fun `Backspace on an empty paragraph goes back to the end of the one before`() {
        val writer = Writer()
        writer.type("One.\n")
        writer.backspace()
        writer.type("!")
        assertEquals("One.!", writer.saved?.body)
    }

    @Test
    fun `the cursor never stops inside the empty line between two paragraphs`() {
        val writer = Writer("One.\n\nTwo.")
        writer.put(4)
        writer.put(5)
        assertEquals(TextRange(6), writer.page.active.value.selection)
        writer.put(5)
        assertEquals(TextRange(4), writer.page.active.value.selection)
    }

    @Test
    fun `Enter in a poem starts a line and Enter twice a stanza`() {
        val writer = Writer(isPoem = true)
        writer.type("Rain\non glass\n\nnight")
        assertEquals("Rain  \non glass\n\nnight", writer.saved?.body)
        writer.put(writer.text.length - "night".length)
        writer.backspace()
        assertEquals("Rain  \non glass  \nnight", writer.saved?.body)
    }

    @Test
    fun `pasted lines become paragraphs in prose`() {
        val writer = Writer()
        writer.insert("One.\r\nTwo.\n\nThree.")
        assertEquals("One.\n\nTwo.\n\nThree.", writer.saved?.body)
    }

    @Test
    fun `Bold on selected words goes on and off`() {
        val writer = Writer("One two three")
        writer.put(4, 7)
        writer.page.toggle(Emphasis.Bold)
        assertEquals("One **two** three", writer.saved?.body)
        assertTrue(writer.page.isOn(Emphasis.Bold))
        writer.page.toggle(Emphasis.Bold)
        assertEquals("One two three", writer.saved?.body)
    }

    @Test
    fun `Italic pressed before typing counts for the next words only`() {
        val writer = Writer("One ")
        writer.put(3)
        writer.type(" ")
        writer.page.toggle(Emphasis.Italic)
        writer.type("two")
        assertTrue(writer.page.isOn(Emphasis.Italic))
        writer.page.toggle(Emphasis.Italic)
        writer.type(" three")
        assertEquals("One *two* three", writer.saved?.body)
    }

    @Test
    fun `Italic is forgotten when the cursor moves away`() {
        val writer = Writer("One two")
        writer.put(3)
        writer.page.toggle(Emphasis.Italic)
        writer.put(7)
        assertFalse(writer.page.isOn(Emphasis.Italic))
    }

    @Test
    fun `a scene break stands alone and the writer goes on after it`() {
        val writer = Writer("One.")
        writer.put(4)
        writer.page.addSceneBreak()
        writer.type("Two.")
        assertEquals("One.\n\n* * *\n\nTwo.", writer.saved?.body)
    }

    @Test
    fun `a scene break splits the paragraph it lands in`() {
        val writer = Writer("One. Two.\n\nThree.")
        writer.put(4)
        writer.page.addSceneBreak()
        assertEquals("One.\n\n* * *\n\nTwo.\n\nThree.", writer.saved?.body)
        writer.put(writer.text.indexOf("\n\nThree."))
        writer.page.addSceneBreak()
        assertEquals("One.\n\n* * *\n\nTwo.\n\n* * *\n\nThree.", writer.saved?.body)
        writer.type("X")
        assertTrue(writer.saved!!.body.endsWith("\n\nXThree."))
    }

    @Test
    fun `a corrected word keeps its look and the keyboard's own marks`() {
        val writer = Writer("a **teh** b")
        val typed = TextFieldValue("a the b", TextRange(5), composition = TextRange(2, 5))
        writer.page.type(writer.page.active, typed)
        assertEquals("a **the** b", writer.saved?.body)
        assertEquals(TextRange(2, 5), writer.page.active.value.composition)
    }

    @Test
    fun `text before and after a list is changed and the list stays`() {
        val writer = Writer("One.\n\n* a\n* b\n\nTwo.")
        val fields = writer.page.parts.filterIsInstance<EditorPart.Field>()
        writer.page.focus(fields.first())
        writer.put(4)
        writer.type("!")
        assertEquals("One.!\n\n* a\n* b\n\nTwo.", writer.saved?.body)
    }

    @Test
    fun `a chapter of the longest size is ready fast enough to type in`() {
        val writer = Writer("Some **bold** words in a long chapter.\n\n".repeat(2_500))
        writer.put(10)
        writer.type("aaaaa")
        val start = System.nanoTime()
        writer.type("aaaaaaaaaa")
        val each = (System.nanoTime() - start) / 10_000_000
        println("ONE KEY: $each ms")
        assertTrue("One key took $each ms", each < 500)
    }
}
