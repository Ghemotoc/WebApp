/*
 * Cuts a stored chapter into what the app's editor can change and what it only shows (S1-E16-13).
 * Who calls it: ChapterEditorState, when a chapter opens and after each change.
 * What it calls next: the reader's ChapterMarkdown.kt to understand the text, WrittenMarkdown.kt to
 * store it.
 *
 * The rule: nothing the writer made on the website may be lost here. Lists, pictures, cards and
 * anything the editor can't hold stay exactly as they are stored. Each paragraph is written and
 * read back before it counts as one the editor can change, and so is the whole chapter.
 */
package tech.ghemotoc.ui.write

import tech.ghemotoc.core.rules.chapterBlocks
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts

/** A part of the chapter on the editor's page. */
sealed interface ChapterSection {
    /** Paragraphs the writer changes here, in one text field. */
    data class Written(val text: EditorText) : ChapterSection

    /** Something the app only shows. @property markdown it as stored, which never changes here. */
    data class Kept(val markdown: String) : ChapterSection
}

/**
 * Cuts a chapter into its sections. There is always a text field at the start, at the end and
 * between two kept parts, so the writer can go on anywhere.
 *
 * @param isPoem in a poem every new line counts; in prose one alone is only a space.
 */
fun chapterSections(markdown: String, isPoem: Boolean): List<ChapterSection> {
    val stored = markdown.replace("\r\n", "\n")
    val sections = mutableListOf<ChapterSection>()
    var paragraphs = emptyList<EditorText>()
    for (block in chapterBlocks(stored)) {
        val paragraph = paragraphOrNull(block.text, isPoem)
        if (paragraph != null) {
            paragraphs = paragraphs + paragraph
            continue
        }
        sections.add(ChapterSection.Written(joined(paragraphs)))
        paragraphs = emptyList()
        sections.add(ChapterSection.Kept(block.text))
    }
    sections.add(ChapterSection.Written(joined(paragraphs)))
    val isSame = meaningOf(markdownOf(sections, isPoem), isPoem) == meaningOf(stored, isPoem)
    // A block that means something else beside its neighbours: the whole chapter stays as it is.
    return if (isSame) sections else listOf(ChapterSection.Written(EditorText()), ChapterSection.Kept(stored), ChapterSection.Written(EditorText()))
}

/** The whole chapter as it is stored. */
fun markdownOf(sections: List<ChapterSection>, isPoem: Boolean): String =
    sections.map { section ->
        when (section) {
            is ChapterSection.Written -> markdownOf(section.text, isPoem)
            is ChapterSection.Kept -> section.markdown
        }
    }.filter { it.isNotEmpty() }.joinToString(PARAGRAPH_GAP)

/** Paragraphs in one text, an empty line between them. */
private fun joined(paragraphs: List<EditorText>): EditorText {
    if (paragraphs.isEmpty()) return EditorText()
    val gap = List(PARAGRAPH_GAP.length) { PlainLook }
    return EditorText(
        paragraphs.joinToString(PARAGRAPH_GAP) { it.text },
        paragraphs.flatMapIndexed { index, paragraph -> if (index == 0) paragraph.looks else gap + paragraph.looks },
    )
}

/** One stored block as a paragraph of the editor, or null when the editor would change it. */
private fun paragraphOrNull(markdown: String, isPoem: Boolean): EditorText? {
    // Two spaces in front belong to a list above, or make code of it.
    if (markdown.startsWith("  ") || markdown.startsWith("\t")) return null
    val part = chapterParts(markdown).singleOrNull() ?: return null
    val text = editorTextOf(part, isPoem) ?: return null
    val isSame = meaningOf(markdownOf(text, isPoem), isPoem) == meaningOf(markdown, isPoem)
    return text.takeIf { isSame && paragraphRanges(it.text).size == 1 }
}

/** The part as the editor holds it, or null for a kind it doesn't have. */
private fun editorTextOf(part: ChapterPart, isPoem: Boolean): EditorText? = when (part) {
    is ChapterPart.Paragraph -> editorTextOf(part.runs, ParagraphKind.Body, isPoem)
    is ChapterPart.Heading ->
        editorTextOf(part.runs, if (part.level == 2) ParagraphKind.Heading else ParagraphKind.SmallHeading, isPoem)
    is ChapterPart.Quote ->
        (part.parts.singleOrNull() as? ChapterPart.Paragraph)?.let { editorTextOf(it.runs, ParagraphKind.Quote, isPoem) }
    ChapterPart.SceneBreak -> EditorText(SCENE_BREAK, List(SCENE_BREAK.length) { PlainLook })
    is ChapterPart.ItemList, is ChapterPart.Picture, is ChapterPart.Card, is LayoutRow -> null
}

private fun editorTextOf(runs: List<TextRun>, kind: ParagraphKind, isPoem: Boolean): EditorText {
    val text = StringBuilder()
    val looks = mutableListOf<CharacterLook>()
    fun add(words: String, look: CharacterLook) {
        text.append(words)
        repeat(words.length) { looks.add(look) }
    }
    for (run in runs) {
        when (run) {
            is TextRun.Words -> {
                val words = if (isPoem) run.text else run.text.replace('\n', ' ')
                add(words, CharacterLook(run.isBold, run.isItalic, run.link, kind = kind))
            }
            TextRun.LineBreak -> add("\n", CharacterLook(kind = kind))
            is TextRun.Footnote -> add(FOOTNOTE_SIGN.toString(), CharacterLook(note = run.note, kind = kind))
        }
    }
    return EditorText(text.toString(), looks)
}

/** What a reader sees of [markdown]: two texts with the same meaning are the same chapter. */
private fun meaningOf(markdown: String, isPoem: Boolean): List<ChapterPart> = chapterParts(markdown).map { it.normal(isPoem) }

private fun ChapterPart.normal(isPoem: Boolean): ChapterPart = when (this) {
    is ChapterPart.Paragraph -> copy(runs = normal(runs, isPoem))
    is ChapterPart.Heading -> copy(runs = normal(runs, isPoem))
    is ChapterPart.Quote -> copy(parts = parts.map { it.normal(isPoem) })
    is ChapterPart.ItemList -> copy(items = items.map { item -> item.map { it.normal(isPoem) } })
    ChapterPart.SceneBreak, is ChapterPart.Picture, is ChapterPart.Card, is LayoutRow -> this
}

/** Runs with a lone new line read as the layout reads it: a line break in a poem, else a space. */
private fun normal(runs: List<TextRun>, isPoem: Boolean): List<TextRun> = runs.flatMap { run ->
    when {
        run !is TextRun.Words || '\n' !in run.text -> listOf(run)
        !isPoem -> listOf(run.copy(text = run.text.replace('\n', ' ')))
        else -> run.text.split('\n').flatMapIndexed { index, words ->
            val line = listOf(run.copy(text = words)).filter { it.text.isNotEmpty() }
            if (index == 0) line else listOf(TextRun.LineBreak) + line
        }
    }
}
