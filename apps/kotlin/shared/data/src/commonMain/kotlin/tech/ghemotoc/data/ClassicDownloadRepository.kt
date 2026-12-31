/*
 * Asks whether this reader may download a classic, and reads its chapters for the file
 * (S1-E16-32; the website's src/features/classic-download/, S1-E5-31).
 * Who calls it: the story page, before it draws the Download button, and ClassicBookMaker in
 * :shared:ui, which makes the file.
 * What it calls next: classic_download(), which holds every rule (the switch, the check of the
 * text, the rights, the country and the age), and get_chapter() through StoryRepository, exactly as
 * the reader does. A download is never counted as a read, so record_chapter_read() isn't called.
 */
package tech.ghemotoc.data

import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.database.ClassicDownloadRpc

/** Reads what a downloaded classic is made of. */
class ClassicDownloadRepository(private val calls: DatabaseCalls) {
    private val stories = StoryRepository(calls)

    /**
     * The facts of the book for its publisher's page.
     *
     * @return null when this reader may not download the book; the page then has no button.
     */
    suspend fun facts(storySlug: String): DataResult<ClassicDownloadAnswer?> = calls.call(
        ClassicDownloadRpc.NAME,
        ClassicDownloadRpc.Args(storySlug = storySlug),
        ClassicDownloadRpc.Args.serializer(),
        ClassicDownloadAnswer.serializer().nullable,
    )

    /**
     * Reads every chapter with its whole text, a few at a time.
     *
     * @param chapterCodes the chapters in order.
     * @param onArrived gets how many have arrived, after each one.
     */
    suspend fun chapters(storySlug: String, chapterCodes: List<String>, onArrived: (Int) -> Unit): WholeChapters =
        readWholeChapters(chapterCodes, read = { stories.chapter(storySlug, it) }, onArrived)
}

/** Every chapter of a file, or the place where the reading stopped. */
sealed interface WholeChapters {
    /** All of them, in the order asked for; each has a text. */
    data class Arrived(val chapters: List<ChapterAnswer>) : WholeChapters

    /**
     * One chapter didn't arrive, so there is no file at all.
     *
     * @property chapterNumber its place in the list, counted from 1.
     * @property problem why, or null when it came without its whole text.
     */
    data class StoppedAt(val chapterNumber: Int, val problem: DataProblem?) : WholeChapters
}
