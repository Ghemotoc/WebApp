/*
 * Makes the file of one of the member's stories (S1-E16-41; board D19; the website's
 * src/features/data-export/lib/storyDownload.ts).
 * Who calls it: StoryDownloadWindow.
 * What it calls next: storyFile() or storyMarkdown(), OwnFileWriter and BookShelf.
 */
package tech.ghemotoc.ui.ownfiles

import okio.ByteString
import okio.ByteString.Companion.encodeUtf8
import okio.IOException
import tech.ghemotoc.data.OwnChapterRow
import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.data.OwnStoryRow
import tech.ghemotoc.ui.bookfile.BookShelf

private const val PUBLISHED = "published"

/** Which chapters go in the file. */
enum class StoryPart { WHOLE, PUBLISHED, CHAPTER }

/** What the member picked. @property chapter the place of the chapter that "One chapter" stands for. */
data class StoryChoice(val part: StoryPart, val chapter: Int, val format: OwnFormat)

/** The chapters of [choice], in order; empty when none fits. */
fun chaptersFor(choice: StoryChoice, chapters: List<OwnChapterRow>): List<OwnChapterRow> = when (choice.part) {
    StoryPart.WHOLE -> chapters
    StoryPart.PUBLISHED -> chapters.filter { it.status == PUBLISHED }
    StoryPart.CHAPTER -> chapters.filter { it.position == choice.chapter }
}

/** "the-lift.docx", or "the-lift-3.docx" for one chapter. */
fun storyFileName(slug: String, choice: StoryChoice): String {
    val chapter = if (choice.part == StoryPart.CHAPTER) "-${choice.chapter}" else ""
    return "${fileNameOfSlug(slug)}$chapter.${choice.format.ending}"
}

/** Makes the file. */
internal class StoryDownloadMaker(
    private val writer: OwnFileWriter,
    private val words: FileWords,
    private val shelf: BookShelf,
) {
    /** Cancelling the coroutine stops the work and leaves no half file. */
    suspend fun make(story: OwnStoryRow, records: OwnRecords, choice: StoryChoice): FileResult {
        val chapters = chaptersFor(choice, records.chaptersOf(story))
        val bytes = bytesOf(story, chapters, records, choice.format) ?: return FileResult.NotMade(FileFault.NO_PDF)
        return try {
            FileResult.Made(shelf.put(storyFileName(story.slug, choice), choice.format) { it.write(bytes) })
        } catch (_: IOException) {
            // The phone is full, or its temporary folder is closed to the app.
            FileResult.NotMade(FileFault.NOT_MADE)
        }
    }

    /** The file's content, or null when this phone can't make the PDF. */
    private suspend fun bytesOf(
        story: OwnStoryRow,
        chapters: List<OwnChapterRow>,
        records: OwnRecords,
        format: OwnFormat,
    ): ByteString? {
        if (format == OwnFormat.MARKDOWN) return storyMarkdown(story, chapters, records, words).encodeUtf8()
        val file = storyFile(story, chapters, records, words)
        val pictures = writer.picturesOf(listOf(file), records.tables)
        return if (format == OwnFormat.WORD) writer.word(file, pictures) else writer.pdf(file, pictures)
    }
}
