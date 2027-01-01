/*
 * The words of a guide's blocks, as parts the reader draws (S1-E16-45).
 * Who calls it: GuideText for the steps; GuideCards for the exercise.
 * What it calls next: guideParts() for a text in Markdown. GuideBlocksTest covers it.
 *
 * The app draws no block the way the website does: a title is bold, a scene stands in from the edge
 * like a quotation, rows and points are lists, and the notes come under their scene.
 */
package tech.ghemotoc.ui.guides

import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun

/**
 * A step's text with its blocks in place.
 *
 * @param body the text's parts, a list counting as one.
 * @param blocks in the team's order, which they keep where two stand in the same place.
 * @param slip the word before a crossed-out line, so that the line through it isn't the only sign.
 */
internal fun withBlocks(body: List<ChapterPart>, blocks: List<GuideBlock>, slip: String): List<ChapterPart> {
    val byPlace = blocks.groupBy { (it.afterParagraph ?: body.size).coerceIn(0, body.size) }
    return (0..body.size).flatMap { place ->
        val before = if (place == 0) emptyList() else listOf(body[place - 1])
        before + byPlace[place].orEmpty().flatMap { it.parts(slip) }
    }
}

/** The words of one block. */
private fun GuideBlock.parts(slip: String): List<ChapterPart> = when (this) {
    is GuideBlock.Picture -> guideParts(altText) + guideParts(caption) + list(marks.orEmpty()) { pictureNote(it) }
    is GuideBlock.Scenes -> guideParts(question) + cards.flatMap { sceneParts(it, slip) }
    is GuideBlock.MarkedScene -> quote(guideParts(scene)) + notes(marks)
    is GuideBlock.FilledCard -> bold(name) + guideParts(line) + list(rows) { row ->
        titled(row.label, row.text) + guideParts(row.chapter)
    }
    is GuideBlock.LineInTime -> timeLine(timePoints)
    is GuideBlock.Checklist -> textList(questions)
}

/** A scene: its title, what stands before it, its words and what the guide says about them. */
private fun sceneParts(card: GuideScene, slip: String): List<ChapterPart> =
    bold(card.title) +
        guideParts(card.lineBefore) +
        crossedOut(card.crossedOutLine, slip) +
        quote(guideParts(card.scene) + guideParts(card.source)) +
        timeLine(card.timePoints.orEmpty()) +
        notes(card.marks.orEmpty())

/** The points under each other; the one that stands out is bold to its end. */
internal fun timeLine(points: List<GuideTimePoint>): List<ChapterPart> = list(points) { point ->
    if (point.standsOut) listOf(twoLines(boldRun(point.title.orEmpty()), boldRun(point.line))) else titled(point.title, point.line)
}

/** Texts under each other, each with its bullet. */
internal fun textList(texts: List<String>): List<ChapterPart> = list(texts) { guideParts(it) }

/** The words in bold, or nothing when there are none. */
internal fun bold(words: String?): List<ChapterPart> =
    if (words.isNullOrBlank()) emptyList() else listOf(ChapterPart.Paragraph(listOf(boldRun(words))))

private fun notes(marks: List<GuidePhraseNote>) = list(marks) { titled(it.phrase, it.note) }

private fun pictureNote(mark: GuidePictureNote) = titled(mark.title, mark.note) + guideParts(mark.source)

private fun boldRun(words: String) = TextRun.Words(filled(words), isBold = true)

private fun quote(parts: List<ChapterPart>): List<ChapterPart> =
    if (parts.isEmpty()) emptyList() else listOf(ChapterPart.Quote(parts))

/** One bullet for each of [items]; one without words gets none. */
private fun <T> list(items: List<T>, partsOf: (T) -> List<ChapterPart>): List<ChapterPart> {
    val filledItems = items.map(partsOf).filter { it.isNotEmpty() }
    return if (filledItems.isEmpty()) emptyList() else listOf(ChapterPart.ItemList(firstNumber = null, filledItems))
}

/** A bold title with its text on the next line, in one paragraph, so a screen reader says them together. */
private fun titled(title: String?, text: String): List<ChapterPart> {
    if (title.isNullOrBlank()) return guideParts(text)
    val parts = guideParts(text)
    val first = parts.firstOrNull() as? ChapterPart.Paragraph ?: return bold(title) + parts
    return listOf(twoLines(boldRun(title), *first.runs.toTypedArray())) + parts.drop(1)
}

/** The line that the scene replaces, with a line through it and the word that says so. */
private fun crossedOut(line: String?, slip: String): List<ChapterPart> =
    if (line.isNullOrBlank()) emptyList() else listOf(twoLines(boldRun(slip), TextRun.Words(filled(line), isCrossedOut = true)))

/** [title] on a line of its own, then [words]. */
private fun twoLines(title: TextRun, vararg words: TextRun) = ChapterPart.Paragraph(listOf(title, TextRun.LineBreak) + words)
