/*
 * Lines a translation up with its original, paragraph by paragraph (S1-E16-40).
 * Who calls it: the page where a writer translates a chapter.
 * What it calls next: nothing.
 * The Kotlin port of src/features/story-languages/lib/paragraphs.ts; both run the cases in
 * contracts/rule-cases/translation-paragraphs.json.
 *
 * The rules, the same as on the website:
 * - a paragraph left empty is saved as the original, so the two texts stay in step;
 * - a draft paragraph that is word for word the original counts as not translated yet;
 * - the last field also holds anything the draft has beyond the original's paragraphs.
 */
package tech.ghemotoc.core.rules

/** What stands between two paragraphs in a stored chapter. */
private const val GAP = "\n\n"

/** The paragraphs of [body], without the empty lines between them. */
fun splitParagraphs(body: String): List<String> {
    val paragraphs = mutableListOf<String>()
    val lines = mutableListOf<String>()
    // One empty line more at the end closes the last paragraph too.
    for (line in body.lines() + "") {
        if (line.isNotBlank()) {
            lines += line
        } else if (lines.isNotEmpty()) {
            paragraphs += lines.joinToString("\n").trim()
            lines.clear()
        }
    }
    return paragraphs
}

/** What each field holds when [draftBody] opens beside [originals]; empty where nothing is translated. */
fun translationFields(originals: List<String>, draftBody: String): List<String> {
    val draft = splitParagraphs(draftBody)
    return originals.mapIndexed { index, original ->
        val isLast = index == originals.lastIndex
        val words = if (isLast) draft.drop(index).joinToString(GAP) else draft.getOrElse(index) { "" }
        if (words == original) "" else words
    }
}

/** The body to save: each field, or the original where the field is empty. */
fun composeTranslation(originals: List<String>, fields: List<String>): String =
    originals.mapIndexed { index, original ->
        val typed = fields.getOrElse(index) { "" }.trim()
        // An empty line inside a field would push every later paragraph one place down. Nothing
        // comes after the last field, so that one keeps its empty lines.
        val words = if (index == originals.lastIndex) typed else typed.lines().filter { it.isNotBlank() }.joinToString("\n")
        words.ifEmpty { original }
    }.joinToString(GAP)

/** How many [fields] have something in them. */
fun translatedCount(fields: List<String>): Int = fields.count { it.isNotBlank() }
