/*
 * Puts a film script's lines where a screenplay has them, in a Word file (S1-E16-93; the website's
 * src/lib/word/layoutsToWord.ts, with the same measures).
 * Who calls it: WordParagraphs.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.core.rules.ScriptKind
import tech.ghemotoc.ui.bookfile.isInCapitals

/** Courier 12, the letters of every screenplay; Word counts in half points. */
private const val SCRIPT_FONT = "Courier New"
private const val SCRIPT_SIZE = 24

/** The space above a scene, and above a line that doesn't follow its speaker, in twentieths of a point. */
private const val ABOVE_SCENE = 480
private const val ABOVE_LINE = 240

/** How a script's line of [kind] looks; names, scenes and transitions print in capitals. */
internal fun scriptLook(kind: ScriptKind): WordLook {
    val look = WordLook(before = ABOVE_LINE, after = 0, letters = WordLetters(SCRIPT_FONT, SCRIPT_SIZE, kind.isInCapitals))
    return when (kind) {
        ScriptKind.SCENE -> look.copy(before = ABOVE_SCENE, staysWithNext = true)
        ScriptKind.ACTION -> look
        ScriptKind.CHARACTER -> look.copy(left = 3168, staysWithNext = true)
        ScriptKind.BRACKET -> look.copy(before = 0, left = 2304, right = 2736, staysWithNext = true)
        ScriptKind.DIALOGUE -> look.copy(before = 0, left = 1440, right = 2160)
        ScriptKind.TRANSITION -> look.copy(isAtEnd = true)
    }
}
