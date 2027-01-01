/* A chapter being translated: what is typed, what is saved, and what stays as it is (S1-E16-40). */
package tech.ghemotoc.android.storylanguages

import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.data.StoryEdition
import tech.ghemotoc.data.StoryEditions
import tech.ghemotoc.ui.storylanguages.LanguagesPage
import tech.ghemotoc.ui.storylanguages.TranslationSheet
import tech.ghemotoc.ui.write.ChapterEditorState
import tech.ghemotoc.ui.write.EditorPart
import tech.ghemotoc.ui.write.WritingLayout

private const val ORIGINAL = "The tide **turned**.\n\n- salt\n- rope\n\nNobody spoke."

class TranslationSheetTest {
    private val saved = mutableListOf<ChapterWords>()

    private fun sheet(body: String = "", title: String = "") = TranslationSheet(ORIGINAL, ChapterWords(title, body), WritingLayout.Prose) { saved += it }

    /** Types [words] in the field, as a keyboard does. */
    private fun ChapterEditorState.write(words: String) {
        val field = parts.filterIsInstance<EditorPart.Field>().first()
        type(field, TextFieldValue(words, TextRange(words.length)))
    }

    @Test
    fun `opening a chapter saves nothing`() {
        val page = sheet()
        assertEquals(3, page.paragraphs.size)
        assertEquals(0, page.translated)
        assertTrue(saved.isEmpty())
    }

    @Test
    fun `an empty paragraph goes out in the original's words`() {
        val page = sheet()
        page.paragraphs.last().field!!.write("Nimeni nu a vorbit.")
        assertEquals(1, page.translated)
        assertEquals("The tide **turned**.\n\n- salt\n- rope\n\nNimeni nu a vorbit.", saved.last().body)
    }

    @Test
    fun `a paragraph in the original's words opens as an empty field`() {
        val page = sheet("The tide **turned**.\n\n- salt\n- rope\n\nNimeni nu a vorbit.")
        assertEquals(1, page.translated)
        assertEquals("", page.paragraphs.first().field!!.parts.filterIsInstance<EditorPart.Field>().first().value.text)
    }

    @Test
    fun `the translation of a heading or a quote is one too, with plain words under it`() {
        val body = "## Low water\n\n> Nobody spoke.\n\n### At noon"
        val page = TranslationSheet(body, ChapterWords("", ""), WritingLayout.Prose) { saved += it }
        page.paragraphs[0].field!!.write("Apă mică\nEra noapte.")
        page.paragraphs[1].field!!.write("Nimeni nu a vorbit.")
        page.paragraphs[2].field!!.write("La prânz")
        assertEquals("## Apă mică\nEra noapte.\n\n> Nimeni nu a vorbit.\n\n### La prânz", saved.last().body)
    }

    @Test
    fun `a title stays on one line and saves with the text`() {
        val page = sheet("The tide **turned**.\n\n- salt\n- rope\n\nNimeni nu a vorbit.")
        page.typeTitle("Mareea\nnoastră")
        assertEquals("Mareea noastră", saved.single().title)
        assertTrue(saved.single().body.endsWith("Nimeni nu a vorbit."))
        page.typeTitle("Mareea noastră")
        assertEquals(1, saved.size)
    }

    @Test
    fun `the buttons at the foot work on the field touched last`() {
        val page = sheet()
        val last = assertNotNull(page.paragraphs.last().field)
        assertEquals(page.paragraphs.first().field, page.active)
        page.focus(last)
        assertEquals(last, page.active)
        assertNull(TranslationSheet("", ChapterWords("", ""), WritingLayout.Prose) {}.active)
    }

    @Test
    fun `a language the story has isn't offered again, and the most languages is a limit`() {
        val editions = listOf(StoryEdition("salt", "en", isOriginal = true), StoryEdition("sare", "ro"))
        val page = LanguagesPage(StoryEditions(mostLanguages = 2, editions), listOf("en", "ro", "sv"))
        assertEquals(listOf("sv"), page.free)
        assertTrue(page.isFull)
    }
}
