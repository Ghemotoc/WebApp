/*
 * Finds the scenes, names and speeches of a film script (S1-E16-90; Kotlin port of the website's
 * src/features/reading/lib/filmScript.ts).
 * Who calls it: ScriptText, and ReaderText for the space between two parts.
 * What it calls next: scriptKindOf(), the rule the website has too.
 *
 * A script is stored as ordinary Markdown: a scene is a small heading, a transition a big one, a
 * name a paragraph in bold and speech a quote.
 */
package tech.ghemotoc.ui.reader

import tech.ghemotoc.core.rules.ScriptKind
import tech.ghemotoc.core.rules.scriptKindOf

/** One block of a film script. */
sealed interface ScriptPart {
    /** A line of one of the six kinds; a name is without its bold. */
    data class Line(val kind: ScriptKind, val runs: List<TextRun>) : ScriptPart

    /** What one character says, and how: the paragraphs of one quote. */
    data class Speech(val lines: List<ScriptPart>) : ScriptPart

    /** Anything else keeps its ordinary look. */
    data class Other(val part: ChapterPart) : ScriptPart
}

/** Reads a chapter's parts as a film script. */
fun scriptParts(parts: List<ChapterPart>): List<ScriptPart> = parts.map { part ->
    when (part) {
        is ChapterPart.Heading -> ScriptPart.Line(scriptKindOf(part.level, isQuoted = false, isAllBold = false, words = ""), part.runs)
        is ChapterPart.Paragraph -> scriptLine(part.runs, isQuoted = false)
        is ChapterPart.Quote -> ScriptPart.Speech(part.parts.map(::spokenLine))
        else -> ScriptPart.Other(part)
    }
}

/** A paragraph inside a quote is said; a list or another quote in it keeps its look. */
private fun spokenLine(part: ChapterPart): ScriptPart =
    if (part is ChapterPart.Paragraph) scriptLine(part.runs, isQuoted = true) else ScriptPart.Other(part)

/** A paragraph as a line of its kind. */
private fun scriptLine(runs: List<TextRun>, isQuoted: Boolean): ScriptPart.Line {
    val kind = scriptKindOf(headingLevel = 0, isQuoted, isAllBold = runs.isAllBold, words = runs.plainText)
    // The name has a look of its own, so it loses the bold it is stored with.
    val drawn = if (kind == ScriptKind.CHARACTER) runs.map { if (it is TextRun.Words) it.copy(isBold = false) else it } else runs
    return ScriptPart.Line(kind, drawn)
}

/** True when there are words and every one of them is bold; a footnote's mark is never bold. */
internal val List<TextRun>.isAllBold: Boolean
    get() {
        if (any { it is TextRun.Footnote }) return false
        val words = filterIsInstance<TextRun.Words>().filter { it.text.isNotBlank() }
        return words.isNotEmpty() && words.all { it.isBold }
    }

/** How far apart two parts of a script stand. */
enum class ScriptGap { NONE, UNDER_SCENE, LINES, ABOVE_SCENE }

/** The space between two parts that follow each other; [under] is null after the last one. */
fun scriptGap(above: ScriptPart, under: ScriptPart?): ScriptGap = when {
    above.isOfKind(ScriptKind.SCENE) -> ScriptGap.UNDER_SCENE
    under.isOfKind(ScriptKind.SCENE) -> ScriptGap.ABOVE_SCENE
    // A speech stands right under the name of who says it.
    under is ScriptPart.Speech && (above is ScriptPart.Speech || above.isOfKind(ScriptKind.CHARACTER)) -> ScriptGap.NONE
    else -> ScriptGap.LINES
}

private fun ScriptPart?.isOfKind(kind: ScriptKind): Boolean = (this as? ScriptPart.Line)?.kind == kind

/** The languages whose small i keeps its dot as a capital. */
private val dottedCapitalLanguages = setOf("tr", "az")

/** [text] in capitals, letter for letter, so that a place in the text stays the same place. */
internal fun inCapitals(text: String, languageCode: String): String = buildString {
    for (letter in text) append(if (letter == 'i' && languageCode in dottedCapitalLanguages) 'İ' else letter.uppercaseChar())
}
