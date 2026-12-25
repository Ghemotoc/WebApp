/*
 * Tests that a chapter comes out of the app's editor as it went in (S1-E16-13; Oscar's "bold,
 * italic or a scene break is the same on the website after saving").
 * Who calls it: `./gradlew :androidApp:testDebugUnitTest`. The website runs the same cases in
 * src/features/writing/lib/chapterWritingCases.test.ts.
 */
package tech.ghemotoc.android.write

import java.io.File
import kotlin.random.Random
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.plainText
import tech.ghemotoc.ui.write.ChapterSection
import tech.ghemotoc.ui.write.CharacterLook
import tech.ghemotoc.ui.write.EditorText
import tech.ghemotoc.ui.write.chapterSections
import tech.ghemotoc.ui.write.markdownOf

/** The shared chapters, from the repository's root. */
private val casesFile = File("../../../contracts/rule-cases/chapter-writing.json")

/** Where bold and italic may differ by a character at the edge, letters never do. */
private data class SeenLetter(val letter: Char, val isBold: Boolean, val isItalic: Boolean)

class ChapterParagraphsTest {
    private fun goAndReturn(markdown: String, isPoem: Boolean = false) =
        markdownOf(chapterSections(markdown, isPoem), isPoem)

    private fun written(markdown: String): EditorText =
        chapterSections(markdown, isPoem = false).filterIsInstance<ChapterSection.Written>().first().text

    @Test
    fun theSharedChaptersComeBackUnchanged() {
        val cases = DataJson.parseToJsonElement(casesFile.readText()).jsonObject.getValue("unchanged").jsonArray
        assertTrue(cases.size > 20)
        for (case in cases) {
            val markdown = case.jsonObject.getValue("markdown").jsonPrimitive.content
            assertEquals(case.jsonObject.getValue("name").jsonPrimitive.content, markdown, goAndReturn(markdown))
        }
    }

    @Test
    fun olderWaysOfWritingALookStayEditable() {
        assertEquals("She *ran* and **hid**.", goAndReturn("She _ran_ and __hid__."))
        assertEquals("One line and another.", goAndReturn("One line\nand another."))
        assertEquals("Salt,  \nsalt.", goAndReturn("Salt,\nsalt.", isPoem = true))
        assertEquals(1, chapterSections("One.\n\n***\n\nTwo.", isPoem = false).size)
    }

    @Test
    fun whatTheEditorCannotHoldIsKeptAsItIs() {
        val chapter = "Before.\n\n- a\n\n  still a\n\n- b\n\n> One.\n>\n> Two.\n\nAfter."
        val sections = chapterSections(chapter, isPoem = false)
        assertEquals("After.", (sections.last() as ChapterSection.Written).text.text)
        assertEquals(chapter, markdownOf(sections, isPoem = false))
    }

    @Test
    fun aChapterThatWouldChangeIsKeptWhole() {
        // The empty line belongs to the code, so its two halves mean something else apart.
        val chapter = "```\n*one*\n\n*two*\n```"
        assertEquals(chapter, goAndReturn(chapter))
    }

    @Test
    fun typedSignsStayWordsAndNeverBecomeALook() {
        for (typed in listOf("*not bold*", "# no", "- no", "---", "===", "1. no", "> no", "&amp;", "![x](y)", "\\", "`x`", "+", "a * b")) {
            val chapter = "Before.\n\n$typed"
            val text = EditorText(chapter, List(chapter.length) { CharacterLook() })
            val parts = chapterParts(markdownOf(text))
            assertEquals(typed, 2, parts.size)
            assertEquals(typed, (parts.last() as ChapterPart.Paragraph).runs.plainText)
        }
        val underlined = EditorText("One\n---", List(7) { CharacterLook() })
        assertTrue(chapterParts(markdownOf(underlined)).single() is ChapterPart.Paragraph)
    }

    @Test
    fun aLookNeverStartsOrEndsWithASpace() {
        val bold = CharacterLook(isBold = true)
        val text = EditorText("one two", List(4) { bold } + List(3) { CharacterLook() })
        assertEquals("**one** two", markdownOf(text))
    }

    @Test
    fun anyMixOfLooksKeepsEveryWordAndTheLookOfEveryLetter() {
        val random = Random(16)
        repeat(4_000) {
            val text = randomText(random)
            val markdown = markdownOf(text)
            val back = lettersOf(chapterParts(markdown))
            assertEquals(markdown, signsIn(text.text), signsIn(wordsOf(chapterParts(markdown))))
            val typed = text.text.indices.filter { text.text[it].isLetter() }
                .map { SeenLetter(text.text[it], text.looks[it].isBold, text.looks[it].isItalic) }
            assertEquals("${text.text} -> $markdown", typed, back)
            // Opened again it is still text the writer can change, with the same looks.
            assertEquals(markdown, typed, lettersOf(chapterParts(markdownOf(written(markdown)))))
        }
    }

    private fun markdownOf(text: EditorText) = markdownOf(listOf(ChapterSection.Written(text)), isPoem = false)

    /** A line of letters, spaces and signs whose look changes now and then. */
    private fun randomText(random: Random): EditorText {
        var look = CharacterLook()
        val looks = mutableListOf<CharacterLook>()
        val text = buildString {
            repeat(random.nextInt(1, 14)) {
                if (random.nextInt(3) == 0) look = CharacterLook(random.nextBoolean(), random.nextBoolean())
                append("aabcă   .,*!-_"[random.nextInt(14)])
                looks.add(look)
            }
        }
        return EditorText(text, looks)
    }

    private fun signsIn(text: String) = text.filterNot { it.isWhitespace() }

    private fun wordsOf(parts: List<ChapterPart>): String =
        parts.filterIsInstance<ChapterPart.Paragraph>().joinToString("") { it.runs.plainText }

    private fun lettersOf(parts: List<ChapterPart>): List<SeenLetter> =
        parts.filterIsInstance<ChapterPart.Paragraph>().flatMap { it.runs }.filterIsInstance<TextRun.Words>()
            .flatMap { run -> run.text.filter { it.isLetter() }.map { SeenLetter(it, run.isBold, run.isItalic) } }
}
