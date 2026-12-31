/*
 * Makes a classic's file on the phone, from the first chapter to the finished file (S1-E16-32; the
 * website's src/features/classic-download/lib/downloadClassic.ts).
 *
 * Nothing is uploaded or written down about who downloaded what. One missing chapter, a changed
 * text or a stop means no file at all, never half a book.
 * Who calls it: the Download dialog on a classic's story page, through rememberClassicBookMaker().
 * What it calls next: ClassicDownloadRepository for the text, planBookFile(), writeBookEpub() or
 * writeBookPdf(), and BookShelf.
 */
package tech.ghemotoc.ui.bookfile

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.withContext
import okio.FileSystem
import okio.IOException
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.data.ClassicDownloadRepository
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.WholeChapters
import tech.ghemotoc.ui.bookfile.pdf.BookPdfResult
import tech.ghemotoc.ui.bookfile.pdf.NoPdfReason
import tech.ghemotoc.ui.bookfile.pdf.PAGE_HEIGHT
import tech.ghemotoc.ui.bookfile.pdf.PAGE_WIDTH
import tech.ghemotoc.ui.bookfile.pdf.PdfFonts
import tech.ghemotoc.ui.bookfile.pdf.newPdfPaper
import tech.ghemotoc.ui.bookfile.pdf.writeBookPdf
import tech.ghemotoc.ui.platform.bookFolder
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.story.publishedChapters
import tech.ghemotoc.ui.theme.GhemotocLightColors

/**
 * What the reader picked.
 *
 * @property chapterCode the one chapter's code, or null for the whole book.
 */
data class ClassicBookChoice(val chapterCode: String?, val format: BookFormat)

/** The finished file, or why there is none. */
sealed interface ClassicBookResult {
    /** The file is ready to open or save. */
    data class Made(val file: BookFile) : ClassicBookResult

    /**
     * A chapter didn't arrive.
     *
     * @property chapterNumber its place among the chapters asked for, counted from 1.
     * @property problem why; null when it came without its whole text.
     */
    data class StoppedAt(val chapterNumber: Int, val problem: DataProblem?) : ClassicBookResult

    /** The book may not be downloaded any more, or its text changed on the way. */
    data object Unavailable : ClassicBookResult

    /** This phone can't print the book as a PDF; the EPUB is still there. */
    data class NoPdf(val reason: NoPdfReason) : ClassicBookResult

    /**
     * The file could not be made.
     *
     * @property problem what the database answered; null when the phone itself could not make it.
     */
    data class NotMade(val problem: DataProblem?) : ClassicBookResult
}

/** Makes the file of one classic. */
class ClassicBookMaker internal constructor(
    private val story: StoryPageAnswer,
    private val repository: ClassicDownloadRepository,
    private val texts: BookFileTexts,
    private val cover: BookCover,
    private val shelf: BookShelf,
) {
    /**
     * Makes the file. Cancelling the coroutine stops it and leaves no half file.
     *
     * @param first what classic_download() said when the button was drawn.
     * @param onArrived gets how many chapters have arrived, after each one.
     */
    suspend fun make(
        first: ClassicDownloadAnswer,
        choice: ClassicBookChoice,
        onArrived: (Int) -> Unit,
    ): ClassicBookResult {
        // Step 1: the text, chapter by chapter, exactly as the reader gets it.
        val codes = choice.chapterCode?.let(::listOf) ?: story.publishedChapters.map { it.code }
        val chapters = when (val answer = repository.chapters(story.slug, codes, onArrived)) {
            is WholeChapters.StoppedAt -> return ClassicBookResult.StoppedAt(answer.chapterNumber, answer.problem)
            is WholeChapters.Arrived -> answer.chapters
        }
        // Step 2: ask again, because the text or the rights may have changed on the way.
        val facts = when (val answer = repository.facts(story.slug)) {
            is DataResult.Failure -> return ClassicBookResult.NotMade(answer.problem)
            is DataResult.Success -> answer.value
        }
        if (facts == null || facts.version != first.version) return ClassicBookResult.Unavailable
        val printed = chapters.flatMap { listOf(it.title, it.body.orEmpty()) } + story.title
        if (namesUnnamedSource(facts, printed)) return ClassicBookResult.Unavailable
        // Step 3: the cover, then the file away from the screen's own thread.
        val picture = cover.picture() ?: return ClassicBookResult.NotMade(problem = null)
        return withContext(Dispatchers.Default) { write(facts, chapters, choice, picture) }
    }

    /** Plans the pages and writes them down. */
    private suspend fun write(
        facts: ClassicDownloadAnswer,
        chapters: List<ChapterAnswer>,
        choice: ClassicBookChoice,
        picture: BookCoverPicture,
    ): ClassicBookResult {
        val sources = chapters.map { it.asSource(texts) }
        val book = bookFacts(story, facts, chapters, texts.author, choice.chapterCode, texts.language)
        val plan = planBookFile(book, sources, texts.wordsFor(facts.author))
        val chapterName = sources.first().place.takeIf { choice.chapterCode != null }
        val name = classicFileName(story.title, chapterName, choice.format.ending)
        return try {
            when (choice.format) {
                BookFormat.EPUB -> ClassicBookResult.Made(shelf.put(name, BookFormat.EPUB) { writeBookEpub(plan, picture.jpeg, it) })
                BookFormat.PDF -> writePdf(plan, picture, name)
            }
        } catch (_: IOException) {
            // The phone is full, or its temporary folder is closed to the app.
            ClassicBookResult.NotMade(problem = null)
        }
    }

    /** Draws the PDF. A long one takes seconds, so a stop is looked for before each paragraph. */
    private suspend fun writePdf(plan: BookFilePlan, picture: BookCoverPicture, name: String): ClassicBookResult {
        val paper = newPdfPaper(bookFonts(), PAGE_WIDTH, PAGE_HEIGHT)
        val job = currentCoroutineContext()
        val pdf = writeBookPdf(plan, picture, GhemotocLightColors.meta, paper) { job.ensureActive() }
        return when (pdf) {
            is BookPdfResult.NotPossible -> ClassicBookResult.NoPdf(pdf.reason)
            is BookPdfResult.Made -> ClassicBookResult.Made(shelf.put(name, BookFormat.PDF) { it.write(pdf.bytes) })
        }
    }
}

/** The book's own font, from the app's files. */
private suspend fun bookFonts() = PdfFonts(
    regular = Res.readBytes("font/literata_regular.ttf"),
    semibold = Res.readBytes("font/literata_semibold.ttf"),
    italic = Res.readBytes("font/literata_italic.ttf"),
)

/**
 * The maker for one classic. It also places the cover on the screen without showing it, because a
 * phone can only turn into a picture what a screen has drawn.
 *
 * Call it only while the dialog shows: the hidden cover is a large picture.
 */
@Composable
fun rememberClassicBookMaker(story: StoryPageAnswer, repository: ClassicDownloadRepository): ClassicBookMaker {
    val texts = bookFileTexts(story)
    val cover = hiddenBookCover(story, texts.author)
    val folder = bookFolder()
    return remember(story, repository, texts.language) {
        ClassicBookMaker(story, repository, texts, cover, BookShelf(folder, FileSystem.SYSTEM))
    }
}
