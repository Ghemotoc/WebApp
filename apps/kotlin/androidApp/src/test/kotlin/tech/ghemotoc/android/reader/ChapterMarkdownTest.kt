/*
 * Reading a chapter's Markdown into parts (APPS-HUB-3): the shapes the website's editor writes and
 * the ones the classics came with.
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.plainText

class ChapterMarkdownTest {
    private fun words(text: String, bold: Boolean = false, italic: Boolean = false, link: String? = null) =
        TextRun.Words(text, bold, italic, link)

    private fun runsOf(markdown: String): List<TextRun> =
        (chapterParts(markdown).single() as ChapterPart.Paragraph).runs

    @Test
    fun `an empty chapter has no parts`() {
        assertEquals(emptyList(), chapterParts(""))
        assertEquals(emptyList(), chapterParts("  \n\n \t"))
    }

    @Test
    fun `blank lines part paragraphs and headings snap to two sizes`() {
        val parts = chapterParts("One\n\n# Two\n\n#### Three\nFour")
        assertEquals(ChapterPart.Heading(2, listOf(words("Two"))), parts[1])
        assertEquals(ChapterPart.Heading(3, listOf(words("Three"))), parts[2])
        assertEquals(ChapterPart.Paragraph(listOf(words("Four"))), parts[3])
    }

    @Test
    fun `bold, italic and both together`() {
        val expected = listOf(words("a "), words("b", bold = true), words(" "), words("c", italic = true), words(" "),
            words("d", bold = true, italic = true))
        assertEquals(expected, runsOf("a **b** *c* ***d***"))
        assertEquals(listOf(words("b "), words("c", italic = true), words(" d")).map { it.copy(isBold = true) }, runsOf("**b *c* d**"))
        assertEquals(listOf(words("c", italic = true)), runsOf("_c_"))
    }

    @Test
    fun `marks that pair with nothing stay as they were typed`() {
        assertEquals("2 * 3 * 4", runsOf("2 * 3 * 4").plainText)
        assertEquals("a snake_case_name", runsOf("a snake_case_name").plainText)
        assertEquals("**open", runsOf("**open").plainText)
        assertEquals(listOf(words("*x* [y] 1. a\\b")), runsOf("\\*x\\* \\[y\\] 1\\. a\\b"))
    }

    @Test
    fun `line breaks and characters written by their code`() {
        assertEquals(listOf(words("one"), TextRun.LineBreak, words("two\nthree")), runsOf("one  \ntwo\nthree"))
        assertEquals(listOf(words("one"), TextRun.LineBreak, words("two")), runsOf("one\\\ntwo"))
        assertEquals("a & b\u00A0— &nope;", runsOf("a &amp; b&nbsp;&#8212; &nope;").plainText)
    }

    @Test
    fun `only web and mail links open`() {
        val link = "https://example.org/a_(b)"
        assertEquals(listOf(words("see "), words("the", bold = true, link = link), words(" page", link = link)),
            runsOf("see [**the** page]($link)"))
        assertEquals(listOf(words("a word")), runsOf("a [word](javascript:alert)"))
        assertEquals(listOf(words("a word")), runsOf("a ![word](https://example.org/x.png)"))
    }

    @Test
    fun `footnotes count through the chapter, quotes and lists included`() {
        val parts = chapterParts("One[first \\[note\\]](footnote:).\n\n> Two[second](footnote:)\n\n- Three[third](footnote:)")
        assertEquals(listOf(words("One"), TextRun.Footnote(1, "first [note]"), words(".")), (parts[0] as ChapterPart.Paragraph).runs)
        val quoted = (parts[1] as ChapterPart.Quote).parts.single() as ChapterPart.Paragraph
        assertEquals(TextRun.Footnote(2, "second"), quoted.runs.last())
        val listed = (parts[2] as ChapterPart.ItemList).items.single().single() as ChapterPart.Paragraph
        assertEquals(TextRun.Footnote(3, "third"), listed.runs.last())
    }

    @Test
    fun `scene breaks, pictures and cards stand alone`() {
        val id = "0b8f7c1e-1111-4222-8333-444455556666"
        val parts = chapterParts("* * *\n\n---\n\n![A lamp](picture:$id)\n\n![A song](embed:$id)")
        assertEquals(
            listOf(ChapterPart.SceneBreak, ChapterPart.SceneBreak, ChapterPart.Picture(id, "A lamp"), ChapterPart.Card(id, "A song")),
            parts,
        )
    }

    @Test
    fun `lists keep their numbers, their depth and their own paragraphs`() {
        val list = chapterParts("3. three\n   more\n\n   again\n4. four\n   - inside").single() as ChapterPart.ItemList
        assertEquals(3, list.firstNumber)
        assertEquals(2, list.items.size)
        assertEquals(2, list.items[0].size)
        assertEquals(null, (list.items[1][1] as ChapterPart.ItemList).firstNumber)
        // A year at the start of a line inside a paragraph is no list.
        assertTrue(chapterParts("It was\n1987. A good year").single() is ChapterPart.Paragraph)
    }

    @Test
    fun `a poem's non-breaking spaces survive`() {
        assertEquals("\u00A0\u00A0\u00A0\u00A0in", runsOf("  \u00A0\u00A0\u00A0\u00A0in").plainText)
    }

    @Test
    fun `strange text never stops the reader`() {
        val strange = listOf("[", "![", "](", "*", "****", "> > > >", "- - x", "```", "&#99999999;", "\\", "[a](footnote:", "1.", "#")
        strange.forEach { chapterParts(it) }
        chapterParts(">".repeat(500) + " deep")
        chapterParts("*a ".repeat(2000) + "[".repeat(2000))
    }
}
