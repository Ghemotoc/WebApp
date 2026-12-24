/*
 * Cuts a legal text into its parts, each with a short and a full version (S1-E16-22; the same rule
 * as the website's src/features/legal/lib/parseLegalDocument.ts).
 * Who calls it: LegalDocumentScreen.
 * What it calls next: nothing; it only reads the words.
 */
package tech.ghemotoc.ui.legal

/**
 * One part of a legal text.
 *
 * @property title such as "2. Who can join".
 * @property short the short version in Markdown, or null for a part that has only one version.
 * @property full the whole wording in Markdown; empty when the short version is all there is.
 */
data class LegalPart(val title: String, val short: String?, val full: String)

/** The lines that start each version, in English and Romanian. */
private val shortMarks = listOf("**In short**", "**Pe scurt**")
private val fullMarks = listOf("**Full text**", "**Text complet**", "**Textul complet**")

/** Notes for the people who draft the texts; no reader sees them. */
private val draftersParts = listOf("Proposed additional sections", "Secțiuni suplimentare propuse")

private const val PART_MARK = "## "

/** The parts of [markdown] in their order; the first is the summary of the whole document. */
fun legalParts(markdown: String): List<LegalPart> =
    markdown.replace("\r\n", "\n")
        // A part starts at each "## " at the beginning of a line; "### " stays inside its part.
        .split(Regex("(?m)^(?=$PART_MARK)"))
        .filter { it.startsWith(PART_MARK) }
        .map(::partIn)
        .filterNot { part -> draftersParts.any { part.title.startsWith(it) } }

/** Reads one part. */
private fun partIn(block: String): LegalPart {
    // Step 1: the heading and the words under it.
    val title = block.lineSequence().first().removePrefix(PART_MARK).trim()
    val words = block.substringAfter('\n', "")

    // Step 2: the two versions, when both have their mark.
    val lines = words.lines()
    val shortAt = lines.indexOfFirst { line -> shortMarks.any(line::startsWith) }
    val fullAt = lines.indexOfFirst { line -> fullMarks.any(line::startsWith) }
    if (shortAt < 0 || fullAt < shortAt) return LegalPart(title, short = null, full = words.trim())
    return LegalPart(
        title,
        short = lines.subList(shortAt + 1, fullAt).joinToString("\n").trim(),
        full = lines.drop(fullAt + 1).joinToString("\n").trim(),
    )
}
