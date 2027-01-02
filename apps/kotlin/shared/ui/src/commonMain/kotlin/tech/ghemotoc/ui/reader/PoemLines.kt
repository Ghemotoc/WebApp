/*
 * Lays out the stanzas and lines of a poem (APPS-HUB-3; Kotlin port of the website's
 * src/features/reading/lib/poemStanzas.ts; board B17).
 * Who calls it: PoemText.
 * What it calls next: bracketNameOf() for the name of a song's part (S1-E16-90).
 */
package tech.ghemotoc.ui.reader

import tech.ghemotoc.core.rules.bracketNameOf

/** Spaces in one indent step, as the editor writes them. */
private const val SPACES_PER_STEP = 4

/** The most indent steps a line can have. */
private const val MOST_STEPS = 4

/** Every how many lines a number shows in the margin. */
private const val NUMBER_EVERY = 5

/** The level of a poem's title inside a chapter. */
private const val POEM_TITLE = 3

/**
 * One line of a poem.
 *
 * @property indentSteps how far in it starts, 0 to 4.
 * @property shownNumber its number when that shows in the margin, or null.
 */
data class PoemLine(val runs: List<TextRun>, val indentSteps: Int, val shownNumber: Int?)

/** One block of a poem. */
sealed interface PoemPart {
    /**
     * A stanza, numbered from 1 for screen readers.
     *
     * @property name of a song's part, such as "Chorus"; null in a poem.
     */
    data class Stanza(val number: Int, val lines: List<PoemLine>, val name: String? = null) : PoemPart

    /** Anything else keeps its ordinary look. */
    data class Other(val part: ChapterPart) : PoemPart
}

/**
 * Reads a chapter's parts as a poem.
 *
 * @param isCentred a centred poem has no indents.
 * @param hasLineNumbers the writer switched line numbers on.
 */
fun poemParts(parts: List<ChapterPart>, isCentred: Boolean, hasLineNumbers: Boolean): List<PoemPart> {
    var stanzaNumber = 0
    var lineNumber = 0
    return parts.map { part ->
        // A poem's title inside the chapter starts another poem, so its lines count from 1 again.
        if (part is ChapterPart.Heading && part.level == POEM_TITLE) lineNumber = 0
        if (part !is ChapterPart.Paragraph) return@map PoemPart.Other(part)
        stanzaNumber++
        val written = linesOf(part.runs)
        // The name of a song's part is no line of it, so it isn't counted.
        val name = songPartName(written.first())
        val lines = written.drop(if (name == null) 0 else 1).map { runs ->
            // An empty line is a pause, not a line of the poem.
            if (runs.plainText.isNotBlank()) lineNumber++
            val isNumbered = hasLineNumbers && runs.plainText.isNotBlank() && lineNumber % NUMBER_EVERY == 0
            poemLine(runs, isCentred, lineNumber.takeIf { isNumbered })
        }
        PoemPart.Stanza(stanzaNumber, lines, name)
    }
}

/** "Chorus" for a line that is only "**[Chorus]**", as the website writes the parts of a song. */
private fun songPartName(line: List<TextRun>): String? = if (line.isAllBold) bracketNameOf(line.plainText) else null

/** Splits a stanza at the writer's line breaks and at plain new lines (older and imported text). */
private fun linesOf(runs: List<TextRun>): List<List<TextRun>> {
    val lines = mutableListOf(mutableListOf<TextRun>())
    for (run in runs) {
        when (run) {
            TextRun.LineBreak -> lines.add(mutableListOf())
            is TextRun.Footnote -> lines.last().add(run)
            is TextRun.Words -> run.text.split('\n').forEachIndexed { index, words ->
                if (index > 0) lines.add(mutableListOf())
                if (words.isNotEmpty()) lines.last().add(run.copy(text = words))
            }
        }
    }
    return lines
}

/** Takes the spaces off the start of a line and turns them into indent steps. */
private fun poemLine(runs: List<TextRun>, isCentred: Boolean, shownNumber: Int?): PoemLine {
    val first = runs.firstOrNull() as? TextRun.Words ?: return PoemLine(runs, 0, shownNumber)
    val spaces = first.text.takeWhile { it == ' ' || it == '\u00A0' }.length
    val steps = if (isCentred) 0 else ((spaces + SPACES_PER_STEP - 1) / SPACES_PER_STEP).coerceAtMost(MOST_STEPS)
    return PoemLine(listOf(first.copy(text = first.text.drop(spaces))) + runs.drop(1), steps, shownNumber)
}
