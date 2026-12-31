/*
 * Cuts a stored chapter into what the app's editor can change and what it only shows (S1-E16-13).
 * Who calls it: ChapterEditorState, when a chapter opens and after each change.
 * What it calls next: the reader's ChapterMarkdown.kt to understand the text, WrittenMarkdown.kt to
 * store it.
 *
 * The rule: nothing the writer made on the website may be lost here. Numbered lists, cards and
 * anything the editor can't hold stay exactly as they are stored. Each paragraph is written and
 * read back before it counts as one the editor can change, and so is the whole chapter.
 */
package tech.ghemotoc.ui.write

import tech.ghemotoc.core.rules.chapterBlocks
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.PlayPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.playParts

/** A part of the chapter on the editor's page. */
sealed interface ChapterSection {
    /** Paragraphs the writer changes here, in one text field. */
    data class Written(val text: EditorText) : ChapterSection

    /** A picture between two texts. @property id its ID in the account. @property alt what it shows, in words. */
    data class Picture(val id: String, val alt: String) : ChapterSection

    /** Something the app only shows. @property markdown it as stored, which never changes here. */
    data class Kept(val markdown: String) : ChapterSection
}

/**
 * Cuts a chapter into its sections. There is always a text field at the start, at the end and
 * between two kept parts, so the writer can go on anywhere.
 */
fun chapterSections(markdown: String, layout: WritingLayout): List<ChapterSection> {
    val stored = markdown.replace("\r\n", "\n")
    val sections = mutableListOf<ChapterSection>()
    var paragraphs = emptyList<EditorText>()
    for (block in chapterBlocks(stored)) {
        val paragraph = paragraphOrNull(block.text, layout)
        if (paragraph != null) {
            paragraphs = paragraphs + paragraph
            continue
        }
        sections.add(ChapterSection.Written(joined(paragraphs)))
        paragraphs = emptyList()
        sections.add(pictureOrNull(block.text, layout) ?: ChapterSection.Kept(block.text))
    }
    sections.add(ChapterSection.Written(joined(paragraphs)))
    val isSame = meaningOf(markdownOf(sections, layout), layout) == meaningOf(stored, layout)
    // A block that means something else beside its neighbours: the whole chapter stays as it is.
    return if (isSame) sections else listOf(ChapterSection.Written(EditorText()), ChapterSection.Kept(stored), ChapterSection.Written(EditorText()))
}

/** The whole chapter as it is stored. */
fun markdownOf(sections: List<ChapterSection>, layout: WritingLayout): String =
    sections.map { section ->
        when (section) {
            is ChapterSection.Written -> markdownOf(section.text, layout)
            is ChapterSection.Picture -> pictureMarkdown(section.id, section.alt)
            is ChapterSection.Kept -> section.markdown
        }
    }.filter { it.isNotEmpty() }.joinToString(PARAGRAPH_GAP)

/** A picture as the website stores it (src/features/writing/lib/chapterPictureNode.ts). */
private fun pictureMarkdown(id: String, alt: String): String = "![${escaped(alt, startsLine = false)}](picture:$id)"

/** One stored block as a picture, or null for anything else. */
private fun pictureOrNull(markdown: String, layout: WritingLayout): ChapterSection.Picture? {
    val part = chapterParts(markdown).singleOrNull() as? ChapterPart.Picture ?: return null
    val isSame = meaningOf(pictureMarkdown(part.pictureId, part.description), layout) == meaningOf(markdown, layout)
    return ChapterSection.Picture(part.pictureId, part.description).takeIf { isSame }
}

/** Paragraphs in one text, an empty line between them. */
internal fun joined(paragraphs: List<EditorText>): EditorText {
    if (paragraphs.isEmpty()) return EditorText()
    val gap = List(PARAGRAPH_GAP.length) { PlainLook }
    return EditorText(
        paragraphs.joinToString(PARAGRAPH_GAP) { it.text },
        paragraphs.flatMapIndexed { index, paragraph -> if (index == 0) paragraph.looks else gap + paragraph.looks },
    )
}

/** One stored block as a paragraph of the editor, or null when the editor would change it. */
private fun paragraphOrNull(markdown: String, layout: WritingLayout): EditorText? {
    // Two spaces in front belong to a list above, or make code of it.
    if (markdown.startsWith("  ") || markdown.startsWith("\t")) return null
    val part = chapterParts(markdown).singleOrNull() ?: return null
    val text = (if (layout == WritingLayout.Play) playTextOf(part) else null) ?: editorTextOf(part, layout) ?: return null
    val isSame = meaningOf(markdownOf(text, layout), layout) == meaningOf(markdown, layout)
    val mostParagraphs = if (text.looks.firstOrNull()?.kind == ParagraphKind.Name) 2 else 1
    return text.takeIf { isSame && paragraphRanges(it.text).size in 1..mostParagraphs }
}

/** A speech or a stage direction, or null for anything else. */
private fun playTextOf(part: ChapterPart): EditorText? = when (val block = playParts(listOf(part)).single()) {
    is PlayPart.Speech -> {
        val name = editorTextOf(listOf(TextRun.Words(block.name)), ParagraphKind.Name, WritingLayout.Play)
        val line = editorTextOf(block.line, ParagraphKind.Line, WritingLayout.Play)
        joined(listOf(name, line).filter { it.text.isNotBlank() })
    }
    is PlayPart.Direction -> editorTextOf(block.runs, ParagraphKind.Direction, WritingLayout.Play).let { text ->
        text.with(Emphasis.Italic, 0, text.text.length, isOn = false)
    }
    is PlayPart.Other -> null
}

/** The part as the editor holds it, or null for a kind it doesn't have. */
private fun editorTextOf(part: ChapterPart, layout: WritingLayout): EditorText? = when (part) {
    is ChapterPart.Paragraph -> editorTextOf(part.runs, ParagraphKind.Body, layout)
    is ChapterPart.Heading ->
        editorTextOf(part.runs, if (part.level == 2) ParagraphKind.Heading else ParagraphKind.SmallHeading, layout)
    is ChapterPart.Quote ->
        (part.parts.singleOrNull() as? ChapterPart.Paragraph)?.let { editorTextOf(it.runs, ParagraphKind.Quote, layout) }
    ChapterPart.SceneBreak -> EditorText(SCENE_BREAK, List(SCENE_BREAK.length) { PlainLook })
    is ChapterPart.ItemList -> if (layout == WritingLayout.Prose) listTextOf(part) else null
    is ChapterPart.Picture, is ChapterPart.Card, is LayoutRow -> null
}

/** A list with bullets whose items are one line each, or null for any other list. */
private fun listTextOf(list: ChapterPart.ItemList): EditorText? {
    if (list.firstNumber != null) return null
    val items = list.items.map { item ->
        val runs = (item.singleOrNull() as? ChapterPart.Paragraph)?.runs ?: return null
        if (TextRun.LineBreak in runs) return null
        editorTextOf(runs, ParagraphKind.Body, WritingLayout.Prose).let { it.replace(0, 0, BULLET, PlainLook) }
    }
    return items.reduceOrNull { list, item ->
        EditorText(list.text + "\n" + item.text, list.looks + PlainLook + item.looks)
    }
}

private fun editorTextOf(runs: List<TextRun>, kind: ParagraphKind, layout: WritingLayout): EditorText {
    val text = StringBuilder()
    val looks = mutableListOf<CharacterLook>()
    fun add(words: String, look: CharacterLook) {
        text.append(words)
        repeat(words.length) { looks.add(look) }
    }
    for (run in runs) {
        when (run) {
            is TextRun.Words -> {
                val words = if (layout == WritingLayout.Poem) run.text else run.text.replace('\n', ' ')
                add(words, CharacterLook(run.isBold, run.isItalic, run.link, kind = kind))
            }
            TextRun.LineBreak -> add("\n", CharacterLook(kind = kind))
            is TextRun.Footnote -> add(FOOTNOTE_SIGN.toString(), CharacterLook(note = run.note, kind = kind))
        }
    }
    return EditorText(text.toString(), looks)
}

/** What a reader sees of [markdown]: two texts with the same meaning are the same chapter. */
private fun meaningOf(markdown: String, layout: WritingLayout): List<PlayPart> {
    val parts = chapterParts(markdown).map { it.normal(layout) }
    return if (layout == WritingLayout.Play) playParts(parts) else parts.map { PlayPart.Other(it) }
}

private fun ChapterPart.normal(layout: WritingLayout): ChapterPart = when (this) {
    is ChapterPart.Paragraph -> copy(runs = normal(runs, layout))
    is ChapterPart.Heading -> copy(runs = normal(runs, layout))
    is ChapterPart.Quote -> copy(parts = parts.map { it.normal(layout) })
    is ChapterPart.ItemList -> copy(items = items.map { item -> item.map { it.normal(layout) } })
    ChapterPart.SceneBreak, is ChapterPart.Picture, is ChapterPart.Card, is LayoutRow -> this
}

/** Runs with a lone new line read as the layout reads it: a line break in a poem, else a space. */
private fun normal(runs: List<TextRun>, layout: WritingLayout): List<TextRun> = runs.flatMap { run ->
    when {
        run !is TextRun.Words || '\n' !in run.text -> listOf(run)
        layout != WritingLayout.Poem -> listOf(run.copy(text = run.text.replace('\n', ' ')))
        else -> run.text.split('\n').flatMapIndexed { index, words ->
            val line = listOf(run.copy(text = words)).filter { it.text.isNotEmpty() }
            if (index == 0) line else listOf(TextRun.LineBreak) + line
        }
    }
}
