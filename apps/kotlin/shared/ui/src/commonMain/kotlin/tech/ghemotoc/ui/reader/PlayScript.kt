/*
 * Finds the speeches and stage directions of a play (APPS-HUB-3; Kotlin port of the website's
 * src/features/reading/lib/playScript.ts; board B16).
 * Who calls it: PlayText.
 * What it calls next: nothing.
 *
 * A speech is a paragraph that opens with a bold name and a colon; a direction is a paragraph
 * that is italic from start to end. That is how the editor and the classics write them.
 */
package tech.ghemotoc.ui.reader

/** The longest name a speech may have (the cast's limit, src/schemas/playCast.ts). */
private const val LONGEST_NAME = 40

/** One block of a play. */
sealed interface PlayPart {
    /** What someone says, with their name above it. */
    data class Speech(val name: String, val line: List<TextRun>) : PlayPart

    /** What happens on stage; [isSetting] for the first one under an act or a scene. */
    data class Direction(val runs: List<TextRun>, val isSetting: Boolean) : PlayPart

    /** Anything else keeps its ordinary look. */
    data class Other(val part: ChapterPart) : PlayPart
}

/** Reads a chapter's parts as a play. */
fun playParts(parts: List<ChapterPart>): List<PlayPart> {
    var isAfterHeading = false
    return parts.map { part ->
        val opensScene = isAfterHeading
        isAfterHeading = part is ChapterPart.Heading
        val runs = (part as? ChapterPart.Paragraph)?.runs
        when {
            runs == null -> PlayPart.Other(part)
            isDirection(runs) -> PlayPart.Direction(runs, opensScene)
            else -> speech(runs) ?: PlayPart.Other(part)
        }
    }
}

/** True when every word is italic and nothing else is said. */
private fun isDirection(runs: List<TextRun>): Boolean {
    val words = runs.filterIsInstance<TextRun.Words>().filter { it.text.isNotBlank() }
    return words.isNotEmpty() && words.all { it.isItalic && !it.isBold }
}

/** The name and the line, or null when the paragraph is no speech. */
private fun speech(runs: List<TextRun>): PlayPart.Speech? {
    // Step 1: the paragraph opens with bold words.
    val first = runs.firstOrNull() as? TextRun.Words ?: return null
    if (!first.isBold) return null
    val bold = first.text.trim()
    val rest = runs.drop(1)
    // Step 2: the colon is the last bold character, or the first one after them.
    val hasColonInside = bold.endsWith(':')
    val hasColonAfter = (rest.firstOrNull() as? TextRun.Words)?.text?.startsWith(':') == true
    if (!hasColonInside && !hasColonAfter) return null
    // Step 3: a name has words and fits the cast's limit.
    val name = bold.removeSuffix(":").trim()
    if (name.isEmpty() || name.length > LONGEST_NAME) return null
    return PlayPart.Speech(name, withoutStart(rest, if (hasColonInside) 0 else 1))
}

/** The runs after the first [count] characters and the spaces behind them. */
private fun withoutStart(runs: List<TextRun>, count: Int): List<TextRun> {
    val first = runs.firstOrNull() as? TextRun.Words ?: return runs
    val text = first.text.drop(count).trimStart()
    return if (text.isEmpty()) runs.drop(1) else listOf(first.copy(text = text)) + runs.drop(1)
}
