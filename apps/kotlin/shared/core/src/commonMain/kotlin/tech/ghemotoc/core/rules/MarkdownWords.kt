/*
 * Writes a writer's own words into Markdown, so they come back as words and never as formatting
 * (S1-E16-13, shared with recipes and how-tos in S1-E16-44; the website's escapeMarkdownText() and
 * chapterPictureMarkdown() in src/features/writing/lib/chapterMarkdown.ts).
 * Who calls it: the chapter editor's WrittenMarkdown.kt and ChapterParagraphs.kt in :shared:ui, and
 * RecipeText.kt and HowToText.kt here.
 * What it calls next: nothing.
 */
package tech.ghemotoc.core.rules

/** Characters that would start a look or a link if they stood alone. */
private const val SPECIAL = "\\*_`[]<>~"

/** A line start Markdown reads as a heading, a quote or a bullet. */
private val markAtStart = Regex("^[#>+-]+(?=\\s|$)")

/** A line start Markdown reads as a numbered list. */
private val numberAtStart = Regex("^([0-9]+)([.)])(?=\\s|$)")

/** A line of only these underlines the line above it, which would make a heading. */
private val underline = Regex("^=+\\s*$")

/** "&amp;" typed as such must not come back as "&". */
private val writtenCharacter = Regex("&(?=#?[0-9A-Za-z]+;)")

/** A stored picture on a line of its own: its escaped description and its ID. */
private val pictureLine = Regex("""!\[((?:[^\]\\]|\\.)*)]\((picture:[^)]*)\)""")

/** A backslash that keeps the character after it from being a mark. */
private val keptCharacter = Regex("""\\(.)""")

/**
 * The words with a backslash before everything Markdown would read as a mark.
 * @param startsLine the words stand at the start of a line, where more is read as a mark.
 */
fun escapedForMarkdown(words: String, startsLine: Boolean): String {
    val inside = buildString {
        for (character in words) {
            if (character in SPECIAL) append('\\')
            append(character)
        }
    }.replace(writtenCharacter, "\\\\&")
    if (!startsLine) return inside
    return inside
        .replace(markAtStart) { "\\" + it.value }
        .replace(underline) { "\\" + it.value }
        .replace(numberAtStart, "$1\\\\$2")
}

/** The picture [id] with its description, as a chapter's text stores it. */
fun pictureMarkdown(id: String, alt: String): String = "![${escapedForMarkdown(alt, startsLine = false)}](picture:$id)"

/** The picture a paragraph is, or null for a paragraph with words in it. */
fun onlyPictureIn(paragraph: String): LayoutPhoto? {
    val (alt, address) = pictureLine.matchEntire(paragraph)?.destructured ?: return null
    val id = pictureIdFromAddress(address) ?: return null
    return LayoutPhoto(id, alt.replace(keptCharacter, "$1"))
}

/** A text on one line: every run of spaces and line breaks becomes one space. */
fun onOneLine(text: String): String = text.split(' ', '\n', '\t', '\r', '\u00A0').filter { it.isNotBlank() }.joinToString(" ")

/** The paragraphs of a text, each on one line, without empty ones. */
fun paragraphsOnOneLine(text: String): List<String> =
    text.split(emptyLine).map { onOneLine(it) }.filter { it.isNotEmpty() }

private val emptyLine = Regex("\\n\\s*\\n")
