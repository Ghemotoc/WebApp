/* Where a note belongs, what a reader can choose, and the numbers beside the text (S1-E16-36). */
package tech.ghemotoc.android.notes

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.notes.NoteCounter
import tech.ghemotoc.ui.notes.chosenWords
import tech.ghemotoc.ui.notes.lineAt
import tech.ghemotoc.ui.notes.linesToChoose
import tech.ghemotoc.ui.notes.oneLine
import tech.ghemotoc.ui.notes.partBlocks
import tech.ghemotoc.ui.notes.tickedAfter
import tech.ghemotoc.ui.notes.tickedLines
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts

private fun sentences(text: String) = linesToChoose(listOf(TextRun.Words(text)), isPoem = false)

private fun verses(text: String) = linesToChoose(listOf(TextRun.Words(text)), isPoem = true)

class NotePlacesTest {
    @Test
    fun `every part of a chapter knows its paragraph's number`() {
        val markdown = "# The lamp room\n\nFirst words.\nSame paragraph.\n\n***\n\n> A quote.\n\n- one\n- two\n\nLast words."
        val blocks = partBlocks(markdown)
        assertEquals(chapterParts(markdown).size, blocks.size)
        assertEquals(blocks.sorted(), blocks)
        assertEquals(1, blocks.first())
        assertEquals(2, blocks[1])
    }

    @Test
    fun `windows line ends change no number`() {
        assertEquals(partBlocks("One.\n\nTwo.\n\nThree."), partBlocks("One.\r\n\r\nTwo.\r\n\r\nThree."))
    }

    @Test
    fun `a paragraph is cut into sentences, and speech stays with who says it`() {
        assertEquals(
            listOf("“Stop!” she said.", "Nobody did…", "Why not?"),
            sentences("“Stop!” she said. Nobody did… Why not?").map { it.text },
        )
    }

    @Test
    fun `a sentence knows where it stands`() {
        val lines = sentences("One two. Three.")
        assertEquals(listOf(0, 9), lines.map { it.start })
        assertEquals(0, lineAt(lines, 3))
        assertEquals(1, lineAt(lines, 14))
        assertNull(lineAt(emptyList(), 3))
    }

    @Test
    fun `a poem is cut into its lines, without the empty ones`() {
        assertEquals(listOf("The tram is late.", "a small umbrella."), verses("The tram is late.\n\n    a small umbrella.").map { it.text })
    }

    @Test
    fun `the words run from the first ticked line to the last`() {
        val lines = sentences("One. Two. Three. Four.")
        assertEquals(ChosenWords("Two. Three. Four.", 5, 22), chosenWords(lines, setOf(1, 3), isPoem = false))
        assertNull(chosenWords(lines, emptySet(), isPoem = false))
        assertEquals("a\nb", chosenWords(verses("a\nb\nc"), setOf(0, 1), isPoem = true)?.text)
    }

    @Test
    fun `the ticks come back when the list opens again`() {
        val lines = sentences("One. Two. Three.")
        assertEquals(setOf(1, 2), tickedLines(lines, chosenWords(lines, setOf(1, 2), isPoem = false)))
        assertEquals(emptySet(), tickedLines(lines, null))
    }

    @Test
    fun `ticks stay one run of lines`() {
        assertEquals(setOf(2), tickedAfter(emptySet(), 2))
        assertEquals(setOf(0, 1, 2), tickedAfter(setOf(2), 0))
        assertEquals(setOf(1, 2), tickedAfter(setOf(0, 1, 2), 0))
        assertEquals(setOf(0, 1), tickedAfter(setOf(0, 1, 2), 2))
        assertEquals(setOf(0), tickedAfter(setOf(0, 1, 2), 1))
        assertEquals(emptySet(), tickedAfter(setOf(1), 1))
    }

    @Test
    fun `a poem's lines are told apart in a quote`() = assertEquals("a / b", oneLine("a\nb"))

    @Test
    fun `the numbers stand beside their paragraphs, and nowhere when comments are off`() {
        val answer = """{"comments_enabled":true,"paragraphs":[{"block":2,"count":3}],"answered":[2],"parts":[{"block":2,"quote":"Two"}]}"""
        val notes = counted(answer)
        assertEquals(3, notes.at(1)?.count)
        assertEquals(true, notes.at(1)?.isAnswered)
        assertEquals(listOf("Two"), notes.at(1)?.words)
        assertEquals(0, notes.at(0)?.count)
        assertNull(notes.at(9))
        assertNull(counted("""{"comments_enabled":false}""").at(1))
        assertNull(counted("null").at(1))
    }

    /** The numbers of a chapter of two paragraphs, for this [answer] of the database. */
    private fun counted(answer: String) = NoteCounter(
        CoroutineScope(Dispatchers.Unconfined),
        FakeHomeDatabase(mutableMapOf("paragraph_comment_counts" to answer)),
        CommentedChapter("salt", "abcd1234"),
        Dispatchers.Unconfined,
    ).apply { read("One.\n\nTwo.") }.notes.value
}
