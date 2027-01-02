/*
 * Turns a chapter's stored text into the pieces a book file draws (S1-E16-32; Kotlin port of the
 * website's src/lib/book-file/chapterToBlocks.ts): paragraphs, headings, quotes, lists, scene
 * breaks, a poem's stanzas, a play's speeches and directions, and the footnotes. A song's parts, an
 * audio drama's sounds and a film script's lines came with S1-E16-93.
 *
 * It reads the text with the reader's own code, so the file says what the screen says. A picture
 * leaves its description in italics, because the rights of a picture inside a classic aren't always
 * clear (Laura, LEGAL, 26 Dec 2026), and a music or video card is left out. A file of a writer's own
 * story has both (S1-E16-41): it hands over a ChapterMedia.
 * Who calls it: planBookFile(), and StoryFile.kt and PlanEntries.kt in ui/ownfiles.
 * What it calls next: chapterParts(), playParts(), soundLine(), poemParts() and scriptParts() in
 * ui/reader/.
 */
package tech.ghemotoc.ui.bookfile

import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.PlayPart
import tech.ghemotoc.ui.reader.PoemPart
import tech.ghemotoc.ui.reader.ScriptPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.playParts
import tech.ghemotoc.ui.reader.poemParts
import tech.ghemotoc.ui.reader.scriptParts
import tech.ghemotoc.ui.reader.soundLine

/** A new line inside words is only a space, as on a web page. */
private val newLineInWords = Regex("""\s*\n\s*""")

/**
 * What a writer's own file puts in place of a chapter's pictures and its music and video cards.
 *
 * @property picture makes the piece of a picture from its ID and its description.
 * @property card makes the line of a card from its ID.
 */
class ChapterMedia(
    val picture: (pictureId: String, description: String) -> BookBlock,
    val card: (cardId: String) -> BookBlock,
)

/**
 * A chapter's text as pieces, in reading order, with the footnotes last.
 *
 * @param media null for a classic, whose file has neither pictures nor cards.
 */
fun chapterBlocks(chapter: BookChapterSource, media: ChapterMedia? = null): List<BookBlock> =
    ChapterBlockMaker(media).blocksOf(chapter)

/** Makes the pieces of one chapter and keeps its footnotes for the end. */
private class ChapterBlockMaker(private val media: ChapterMedia?) {
    private val notes = mutableMapOf<Int, String>()

    fun blocksOf(chapter: BookChapterSource): List<BookBlock> {
        // Step 1: each piece by its layout's rules.
        val parts = chapterParts(chapter.markdown)
        val blocks = when (chapter.layout) {
            BookLayout.PROSE -> parts.mapNotNull(::proseBlock)
            BookLayout.PLAY -> playBlocks(parts)
            BookLayout.POEM -> poemBlocks(parts, chapter.isCentredPoem)
            BookLayout.SCRIPT -> parts.flatMap(::scriptBlocks)
        }
        // Step 2: the notes the pieces mentioned, by their numbers.
        if (notes.isEmpty()) return blocks
        return blocks + BookBlock.Notes(notes.entries.sortedBy { it.key }.map { it.value })
    }

    /** One piece by the prose rules, or null when nothing of it is left. */
    private fun proseBlock(part: ChapterPart): BookBlock? = when (part) {
        is ChapterPart.Paragraph -> paragraph(runsOf(part.runs))
        is ChapterPart.Heading -> heading(part, isCentred = false)
        is ChapterPart.Quote -> BookBlock.Quote(part.parts.mapNotNull(::proseBlock))
        is ChapterPart.ItemList -> BookBlock.ItemList(part.firstNumber, part.items.map { it.mapNotNull(::proseBlock) })
        ChapterPart.SceneBreak -> BookBlock.SceneBreak
        is ChapterPart.Picture ->
            if (media == null) {
                paragraph(listOf(BookRun(part.description, isItalic = true)))
            } else {
                media.picture(part.pictureId, part.description)
            }
        is ChapterPart.Card -> media?.card?.invoke(part.cardId)
        // The rows of a guide or a recipe: such a classic has no download (mayHaveDownload).
        is LayoutRow -> null
    }

    private fun paragraph(runs: List<BookRun>): BookBlock? =
        if (runs.any { it.text.isNotBlank() }) BookBlock.Paragraph(runs) else null

    private fun heading(part: ChapterPart.Heading, isCentred: Boolean) =
        BookBlock.Heading(part.level, isCentred, runsOf(part.runs))

    /** A play: acts and scenes in the middle, speeches and directions. */
    private fun playBlocks(parts: List<ChapterPart>): List<BookBlock> =
        playParts(parts).mapIndexedNotNull { index, part ->
            when (part) {
                is PlayPart.Speech -> BookBlock.Speech(part.name, runsOf(part.line))
                is PlayPart.Direction -> {
                    // A direction right after a heading sets the scene. Its italics are the file's own look.
                    val setsScene = parts.getOrNull(index - 1) is ChapterPart.Heading
                    BookBlock.Direction(setsScene, runsOf(part.runs).map { it.copy(isItalic = false) })
                }
                is PlayPart.Other -> soundBlock(part.part) ?: centredHeadingOrProse(part.part)
            }
        }

    /** What is heard in an audio drama, or null for any other piece. */
    private fun soundBlock(part: ChapterPart): BookBlock? = soundLine(part)?.let { BookBlock.Sound(it.word, runsOf(it.line)) }

    /** A film script's piece as its lines; a list, or a quote with one in it, keeps the prose rules. */
    private fun scriptBlocks(part: ChapterPart): List<BookBlock> {
        val script = scriptParts(listOf(part)).single()
        val lines = if (script is ScriptPart.Speech) script.lines else listOf(script)
        if (lines.any { it !is ScriptPart.Line }) return listOfNotNull(proseBlock(part))
        return lines.filterIsInstance<ScriptPart.Line>().map { BookBlock.ScriptLine(it.kind, runsOf(it.runs)) }
    }

    /** A poem: stanzas line by line, and its titles. */
    private fun poemBlocks(parts: List<ChapterPart>, isCentred: Boolean): List<BookBlock> =
        poemParts(parts, isCentred, hasLineNumbers = false).mapNotNull { part ->
            when (part) {
                is PoemPart.Stanza -> {
                    val lines = part.lines.map { BookPoemLine(it.indentSteps, runsOf(it.runs)) }
                    BookBlock.Stanza(isCentred, lines, part.name)
                }
                is PoemPart.Other -> if (isCentred) centredHeadingOrProse(part.part) else proseBlock(part.part)
            }
        }

    private fun centredHeadingOrProse(part: ChapterPart): BookBlock? =
        if (part is ChapterPart.Heading) heading(part, isCentred = true) else proseBlock(part)

    /** The reader's runs as the file's; a footnote leaves its number here and its words for the end. */
    private fun runsOf(runs: List<TextRun>): List<BookRun> = runs.map { run ->
        when (run) {
            is TextRun.Words -> BookRun(run.text.replace(newLineInWords, " "), run.isBold, run.isItalic, run.link)
            TextRun.LineBreak -> BookRun("\n")
            is TextRun.Footnote -> {
                notes[run.number] = run.note
                BookRun(run.number.toString(), noteNumber = run.number)
            }
        }
    }.filter { it.text.isNotEmpty() }
}
