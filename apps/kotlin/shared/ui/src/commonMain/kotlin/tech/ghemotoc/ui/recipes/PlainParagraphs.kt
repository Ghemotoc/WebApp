/*
 * The words of a written chapter, one paragraph each, for the steps of a recipe or a how-to
 * (S1-E16-44; the website's readChapterText() before howToStartFromText()).
 * Who calls it: LayoutPage, when a chapter that has a text gets one of the two layouts.
 * What it calls next: chapterParts(), which reads the stored Markdown.
 */
package tech.ghemotoc.ui.recipes

import tech.ghemotoc.core.rules.pictureMarkdown
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts

/**
 * The chapter's paragraphs with an empty line between them, without their look.
 *
 * Every word stays: a list gives a paragraph for each item, a quote gives its own paragraphs, and a
 * footnote stands in brackets where its number was. Only the marks between two scenes go.
 */
fun plainParagraphs(markdown: String): String = chapterParts(markdown).flatMap { paragraphsOf(it) }.joinToString("\n\n")

private fun paragraphsOf(part: ChapterPart): List<String> = when (part) {
    is ChapterPart.Paragraph -> listOf(wordsOf(part.runs))
    is ChapterPart.Heading -> listOf(wordsOf(part.runs))
    is ChapterPart.Quote -> part.parts.flatMap { paragraphsOf(it) }
    is ChapterPart.ItemList -> part.items.flatten().flatMap { paragraphsOf(it) }
    is ChapterPart.Picture -> listOf(pictureMarkdown(part.pictureId, part.description))
    is ChapterPart.Card -> listOf(part.title)
    ChapterPart.SceneBreak -> emptyList()
    // The other parts are drawn from a recipe's own fields; text never gives them.
    else -> emptyList()
}

private fun wordsOf(runs: List<TextRun>): String = runs.joinToString("") { run ->
    when (run) {
        is TextRun.Words -> run.text
        TextRun.LineBreak -> " "
        is TextRun.Footnote -> " (${run.note})"
    }
}
