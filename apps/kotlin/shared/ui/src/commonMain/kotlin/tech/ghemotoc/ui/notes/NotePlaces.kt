/*
 * Where a note belongs: the paragraph's number, and the lines or sentences a reader can choose in
 * it (S1-E16-36; the website's numberBlocks.ts and textParts.ts).
 * Who calls it: NoteCounter for the numbers; NotesWindow, WordsWindow and NotedPart for the sentences.
 * What it calls next: ChapterMarkdown.kt and core's chapterBlocks(), which cuts the text as the
 * database does. NotePlacesTest covers every function.
 */
package tech.ghemotoc.ui.notes

import tech.ghemotoc.core.rules.blockNumberAt
import tech.ghemotoc.core.rules.chapterBlocks
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.partStartLines
import tech.ghemotoc.ui.reader.plainText

/** The most characters a note's chosen words may have, as in the database. */
const val LONGEST_CHOSEN_WORDS: Int = 1000

/**
 * A line of a poem or a sentence of a paragraph.
 *
 * @property start where it starts in the paragraph's words, in characters.
 */
data class TextLine(val text: String, val start: Int) {
    /** Where it ends. */
    val end: Int get() = start + text.length
}

/** The words a note is on. @property start and [end] where they stand in the paragraph. */
data class ChosenWords(val text: String, val start: Int, val end: Int)

/** The number of the paragraph each part of a chapter starts in, in the order chapterParts() gives them. */
fun partBlocks(markdown: String): List<Int> {
    val text = markdown.replace("\r\n", "\n")
    val blocks = chapterBlocks(text)
    val lineStarts = lineStartsOf(text)
    return partStartLines(text).map { line -> blockNumberAt(blocks, lineStarts[line]) }
}

/** Where each line starts. */
private fun lineStartsOf(text: String): List<Int> =
    listOf(0) + text.indices.filter { text[it] == '\n' }.map { it + 1 }

/** What a reader can choose in a paragraph: a poem's lines, or a paragraph's sentences. */
fun linesToChoose(runs: List<TextRun>, isPoem: Boolean): List<TextLine> =
    if (isPoem) linesOf(runs.plainText) else sentencesOf(runs.plainText.replace('\n', ' '))

/** The lines with words in them. */
private fun linesOf(text: String): List<TextLine> {
    var start = 0
    return text.split('\n').mapNotNull { line ->
        val lineStart = start
        start += line.length + 1
        trimmedLine(line, lineStart)
    }
}

/** A sentence's end: its sign, the quotation marks after it, and the space before the next one. */
private val sentenceEnd = Regex("""[.!?…]+["'”’»)\]]*\s+""")

/** The sentences. "Mr. Pop" stays whole only when a small letter follows, as nothing here knows names. */
private fun sentencesOf(text: String): List<TextLine> {
    val sentences = mutableListOf<TextLine>()
    var start = 0
    for (end in sentenceEnd.findAll(text)) {
        val next = end.range.last + 1
        // "“Stop!” she said" is one sentence.
        if (next < text.length && text[next].isLowerCase()) continue
        trimmedLine(text.substring(start, next), start)?.let(sentences::add)
        start = next
    }
    trimmedLine(text.substring(start), start)?.let(sentences::add)
    return sentences
}

/** [text] without the spaces around it, or null when it has no words. */
private fun trimmedLine(text: String, start: Int): TextLine? {
    val words = text.trim()
    return if (words.isEmpty()) null else TextLine(words, start + text.indexOf(words))
}

/**
 * The words from the first ticked line to the last: a note is on one run of words, so a line
 * between two ticked ones belongs to it.
 *
 * @param ticked the places of the ticked lines.
 * @return the words, or null when nothing is ticked.
 */
fun chosenWords(lines: List<TextLine>, ticked: Set<Int>, isPoem: Boolean): ChosenWords? {
    if (ticked.isEmpty()) return null
    val chosen = lines.subList(ticked.min(), ticked.max() + 1)
    return ChosenWords(chosen.joinToString(if (isPoem) "\n" else " ") { it.text }, chosen.first().start, chosen.last().end)
}

/** The places of the lines that [chosen] covers. */
fun tickedLines(lines: List<TextLine>, chosen: ChosenWords?): Set<Int> {
    if (chosen == null) return emptySet()
    return lines.indices.filter { lines[it].start < chosen.end && lines[it].end > chosen.start }.toSet()
}

/**
 * The ticked places after a tap on [place]: the lines between two ticked ones are ticked too. A tap
 * on a ticked line at either end takes it off; in the middle, it leaves the lines before it.
 */
fun tickedAfter(ticked: Set<Int>, place: Int): Set<Int> = when {
    ticked.isEmpty() -> setOf(place)
    place !in ticked -> (minOf(ticked.min(), place)..maxOf(ticked.max(), place)).toSet()
    place == ticked.min() -> ticked - place
    else -> (ticked.min() until place).toSet()
}

/** The sentence at the character [offset] of a paragraph, or null when there is none. */
fun lineAt(lines: List<TextLine>, offset: Int): Int? = lines.indexOfLast { it.start <= offset }.takeIf { it >= 0 }

/** Chosen words in one line: a poem's lines are told apart by a stroke, as in any quote. */
fun oneLine(words: String): String = words.split('\n').joinToString(" / ")
