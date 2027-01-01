/*
 * A story as one Markdown file, for its writer (S1-E16-41; board D19; the website's
 * src/features/data-export/lib/storyToMarkdown.ts).
 *
 * The text stays as the writer stored it, with three changes so the file stands on its own: notes
 * become numbered footnotes under each chapter, a picture leaves its words, and a music or video
 * card becomes a link.
 * Who calls it: StoryDownloadMaker.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.data.OwnCardRow
import tech.ghemotoc.data.OwnChapterRow
import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.data.OwnStoryRow
import tech.ghemotoc.ui.bookfile.filledWith
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__word__byLine
import tech.ghemotoc.ui.resources.dataExport__word__embedLine
import tech.ghemotoc.ui.resources.dataExport__word__embedMissing
import tech.ghemotoc.ui.resources.dataExport__word__pictureMissing

/** A picture or a card as stored: "![words](picture:…)" or "![words](embed:…)". */
private val media = Regex("""!\[([^]]*)]\((picture|embed):([^)\s]*)\)""")

/** A note as stored, "[words](footnote:)", or a letter with "\" before it, which never opens one. */
private val noteOrEscape = Regex("""\\.|\[((?:[^\[\]\\]|\\.)*)]\(footnote:\)""", RegexOption.DOT_MATCHES_ALL)

private val escape = Regex("""\\(.)""")

/** The whole file, ending in one line break. */
suspend fun storyMarkdown(story: OwnStoryRow, chapters: List<OwnChapterRow>, records: OwnRecords, words: FileWords): String {
    val lines = MediaLines(
        cards = records.tables.cards.associateBy { it.id },
        picture = words.text(Res.string.dataExport__word__pictureMissing),
        card = words.text(Res.string.dataExport__word__embedLine),
        cardIsGone = words.text(Res.string.dataExport__word__embedMissing),
    )
    val pieces = mutableListOf("# ${story.title}", words.text(Res.string.dataExport__word__byLine, records.writerName))
    var noteCount = 0
    for (chapter in chapters) {
        // Step 1: the text with its pictures and cards as words.
        val body = media.replace(chapter.draftBody) { lines.lineFor(it.groupValues[1], it.groupValues[2], it.groupValues[3]) }
        // Step 2: its notes, numbered on from the chapter before.
        val notes = mutableListOf<String>()
        val text = noteOrEscape.replace(body) { found ->
            if (found.value.startsWith("\\")) return@replace found.value
            noteCount++
            notes += "[^$noteCount]: ${escape.replace(found.groupValues[1]) { it.groupValues[1] }}"
            "[^$noteCount]"
        }
        pieces += "## ${words.chapterName(chapter.position, chapter.shownTitle)}"
        pieces += text.trim()
        pieces += notes.joinToString("\n")
    }
    return pieces.filter { it.isNotEmpty() }.joinToString("\n\n", postfix = "\n")
}

/** What stands in place of a picture or a card. */
private class MediaLines(
    private val cards: Map<String, OwnCardRow>,
    private val picture: String,
    private val card: String,
    private val cardIsGone: String,
) {
    fun lineFor(words: String, kind: String, id: String): String {
        if (kind == "picture") return "*${picture.filledWith(words)}*"
        val row = cards[id] ?: return "*$cardIsGone*"
        return "${card.filledWith(row.title ?: row.address)}: <${row.address}>"
    }
}
