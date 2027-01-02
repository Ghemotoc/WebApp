/*
 * A story as a file for its writer: every chapter with its status, its dates and its text
 * (S1-E16-41; board D19; the website's src/features/data-export/lib/storiesForWord.ts and
 * src/lib/word/storyToWord.ts).
 * Who calls it: StoryDownloadMaker and DataCopyMaker.
 * What it calls next: chapterBlocks(), the reader's own code for a chapter's text.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.data.OwnCardRow
import tech.ghemotoc.data.OwnChapterRow
import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.data.OwnStoryRow
import tech.ghemotoc.data.castFrom
import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookChapterSource
import tech.ghemotoc.ui.bookfile.BookLayout
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.ChapterMedia
import tech.ghemotoc.ui.bookfile.chapterBlocks
import tech.ghemotoc.ui.bookfile.filledWith
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.dataExport__word__byLine
import tech.ghemotoc.ui.resources.dataExport__word__chapterNumber
import tech.ghemotoc.ui.resources.dataExport__word__characters
import tech.ghemotoc.ui.resources.dataExport__word__created
import tech.ghemotoc.ui.resources.dataExport__word__embedLine
import tech.ghemotoc.ui.resources.dataExport__word__embedMissing
import tech.ghemotoc.ui.resources.dataExport__word__firstPublished
import tech.ghemotoc.ui.resources.dataExport__word__lastPublished
import tech.ghemotoc.ui.resources.dataExport__word__lastUpdated
import tech.ghemotoc.ui.resources.dataExport__word__notPublishedYet
import tech.ghemotoc.ui.resources.dataExport__word__pictureMissing
import tech.ghemotoc.ui.resources.dataExport__word__status
import tech.ghemotoc.ui.resources.dataExport__word__userId
import tech.ghemotoc.ui.write.isAllowedAddress

private const val PLAY = "play"

/** The stories the writer still has, in the order they were started. */
val OwnRecords.liveStories: List<OwnStoryRow> get() = tables.stories.filter { it.deletedAt == null }

/** The chapters of a story, in order; deleted ones are left out. */
fun OwnRecords.chaptersOf(story: OwnStoryRow): List<OwnChapterRow> =
    tables.chapters.filter { it.storyId == story.id && it.deletedAt == null }.sortedBy { it.position }

/** The newest title: the draft's, or the published one while the draft has none. */
internal val OwnChapterRow.shownTitle: String get() = draftTitle.ifBlank { publishedTitle.orEmpty() }.trim()

/** "Chapter 3: The storm", or "Chapter 3" without a title. */
internal suspend fun FileWords.chapterName(position: Int, title: String): String {
    val number = text(Res.string.dataExport__word__chapterNumber, position)
    return if (title.isBlank()) number else "$number: ${title.trim()}"
}

/** Puts [chapters] of a story in a file. */
suspend fun storyFile(story: OwnStoryRow, chapters: List<OwnChapterRow>, records: OwnRecords, words: FileWords): OwnFile {
    val notYet = words.text(Res.string.dataExport__word__notPublishedYet)
    val media = words.mediaFor(records.tables.cards)
    val firstPlay = chapters.firstOrNull { it.layout == PLAY }
    val cast = castBlocks(castFrom(story.playCast), words)
    return OwnFile(
        title = story.title,
        writerName = records.writerName,
        byLine = words.text(Res.string.dataExport__word__byLine, records.writerName),
        details = filled(
            words.text(Res.string.dataExport__word__userId) to records.userId,
            words.text(Res.string.dataExport__word__created) to words.date(story.createdAt),
            words.text(Res.string.dataExport__word__firstPublished) to (story.firstPublishedAt?.let { words.date(it) } ?: notYet),
            words.text(Res.string.dataExport__word__lastUpdated) to words.date(story.updatedAt),
            words.text(Res.string.dataExport__word__status) to words.named("dataExport__word__storyStatus__", story.status),
        ),
        languageCode = story.languageCode,
        changedAt = story.updatedAt,
        parts = chapters.map { chapter ->
            OwnPart(
                heading = words.chapterName(chapter.position, chapter.shownTitle),
                facts = chapterFacts(chapter, notYet, words),
                blocks = (if (chapter === firstPlay) cast else emptyList()) + chapterBlocks(chapter.asSource, media),
            )
        },
    )
}

/** "Status: Draft · Created: 17 October 2026 · First published: Not published yet". */
private suspend fun chapterFacts(chapter: OwnChapterRow, notYet: String, words: FileWords): String = filled(
    words.text(Res.string.dataExport__word__status) to words.named("dataExport__word__chapterStatus__", chapter.status),
    words.text(Res.string.dataExport__word__created) to words.date(chapter.createdAt),
    words.text(Res.string.dataExport__word__firstPublished) to (chapter.firstPublishedAt?.let { words.date(it) } ?: notYet),
    words.text(Res.string.dataExport__word__lastPublished) to chapter.lastPublishedAt?.let { words.date(it) },
).joinToString(" · ") { "${it.label}: ${it.value}" }

private val OwnChapterRow.asSource: BookChapterSource
    get() = BookChapterSource(
        place = "",
        number = position,
        title = shownTitle,
        markdown = draftBody,
        layout = when (layout) {
            PLAY -> BookLayout.PLAY
            "poem" -> BookLayout.POEM
            "script" -> BookLayout.SCRIPT
            else -> BookLayout.PROSE
        },
        isCentredPoem = poemAlignment == "centre",
    )

/** Writes the lines for pictures and for music and video cards. */
internal suspend fun FileWords.mediaFor(cards: List<OwnCardRow>): ChapterMedia {
    val pictureLine = text(Res.string.dataExport__word__pictureMissing)
    val cardLine = text(Res.string.dataExport__word__embedLine)
    val cardIsGone = text(Res.string.dataExport__word__embedMissing)
    val byId = cards.associateBy { it.id.lowercase() }
    return ChapterMedia(
        picture = { id, description -> BookBlock.Picture(id.lowercase(), description, missingLine = pictureLine.filledWith(description)) },
        card = { id ->
            val card = byId[id.lowercase()]?.takeIf { isAllowedAddress(it.address) }
            val runs = when (card) {
                null -> listOf(BookRun(cardIsGone, isItalic = true))
                else -> listOf(
                    BookRun(cardLine.filledWith(card.title ?: card.address) + " "),
                    BookRun(card.address, link = card.address),
                )
            }
            BookBlock.Line(runs)
        },
    )
}

/** "MARA sings alto, sixteen", one line for each character of a play. */
private suspend fun castBlocks(cast: List<CastMember>, words: FileWords): List<BookBlock> {
    if (cast.isEmpty()) return emptyList()
    val heading = BookRun(words.text(Res.string.dataExport__word__characters))
    return listOf(BookBlock.Heading(level = 2, isCentred = false, runs = listOf(heading))) + cast.map { member ->
        val note = if (member.note.isEmpty()) emptyList() else listOf(BookRun(" ${member.note}"))
        BookBlock.Line(listOf(BookRun(member.name.uppercase(), isBold = true)) + note)
    }
}
