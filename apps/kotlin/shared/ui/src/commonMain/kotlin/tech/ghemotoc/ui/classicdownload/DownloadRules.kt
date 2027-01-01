/*
 * What the Download window of a classic decides from the reader's choices and the maker's answer
 * (S1-E16-32; boards B29b to B29n).
 * Who calls it: ClassicDownloadWindow and its steps.
 * What it calls next: nothing; every function here is plain and tested in DownloadRulesTest.
 */
package tech.ghemotoc.ui.classicdownload

import androidx.compose.runtime.saveable.Saver
import okio.Path.Companion.toPath
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.inPlainLetters
import tech.ghemotoc.ui.bookfile.BookFile
import tech.ghemotoc.ui.bookfile.BookFormat
import tech.ghemotoc.ui.bookfile.ClassicBookChoice
import tech.ghemotoc.ui.bookfile.ClassicBookResult
import tech.ghemotoc.ui.bookfile.pdf.NoPdfReason

/** Screen readers hear the count ten times in a long book, not at every chapter. */
private const val COUNTS_READ_OUT = 10

/**
 * What is ticked in the window.
 *
 * @property chapterCode the chapter that "One chapter" stands for, also while the whole book is ticked.
 */
data class DownloadPicks(val isWholeBook: Boolean, val chapterCode: String, val format: BookFormat) {
    /** The same as the maker takes it. */
    val choice: ClassicBookChoice get() = ClassicBookChoice(chapterCode.takeUnless { isWholeBook }, format)
}

/** The window opens on the whole book, so one press is enough; [currentChapter] is where the reader is. */
fun firstPicks(chapters: List<StoryPageChapterAnswer>, currentChapter: String?, formats: List<BookFormat>): DownloadPicks {
    val chapter = chapters.firstOrNull { it.code == currentChapter } ?: chapters.first()
    return DownloadPicks(isWholeBook = true, chapter.code, formats.first())
}

/** Why there is no file. */
sealed interface DownloadFault {
    /** Nothing arrived, because the phone is offline. */
    data object NoConnection : DownloadFault

    /** The whole book stopped at this chapter, counted from 1. */
    data class StoppedAt(val chapterNumber: Int) : DownloadFault

    /** Any other fault. @property isConnection true when the connection is the likely cause. */
    data class NotMade(val isConnection: Boolean) : DownloadFault

    /** A PDF can't hold this text; an EPUB can. */
    data class NoPdf(val reason: NoPdfReason) : DownloadFault

    /** The book may not be downloaded any more. */
    data object Unavailable : DownloadFault
}

/** Where the window has got to. */
sealed interface DownloadPhase {
    /** The reader picks. */
    data object Choosing : DownloadPhase

    /** The file is being made; leaving this phase stops the work. */
    data object Making : DownloadPhase

    /** The file waits to be opened or saved. */
    data class Ready(val file: BookFile) : DownloadPhase

    /** There is no file. */
    data class Failed(val fault: DownloadFault) : DownloadPhase
}

/**
 * The phase after the maker's answer.
 *
 * @param arrived how many chapters came before it.
 */
fun phaseAfter(result: ClassicBookResult, isWholeBook: Boolean, arrived: Int): DownloadPhase = when (result) {
    is ClassicBookResult.Made -> DownloadPhase.Ready(result.file)
    ClassicBookResult.Unavailable -> DownloadPhase.Failed(DownloadFault.Unavailable)
    is ClassicBookResult.NoPdf -> DownloadPhase.Failed(DownloadFault.NoPdf(result.reason))
    is ClassicBookResult.NotMade -> DownloadPhase.Failed(DownloadFault.NotMade(result.problem == DataProblem.Offline))
    is ClassicBookResult.StoppedAt -> DownloadPhase.Failed(
        when {
            arrived == 0 && result.problem == DataProblem.Offline -> DownloadFault.NoConnection
            isWholeBook -> DownloadFault.StoppedAt(result.chapterNumber)
            // "Stopped at chapter 1" would name the wrong chapter in a file of one.
            else -> DownloadFault.NotMade(isConnection = true)
        },
    )
}

/**
 * The count a screen reader reads out: the last full tenth of the work.
 *
 * @return a number of chapters, or null before the first tenth.
 */
fun countReadOut(arrived: Int, total: Int): Int? {
    if (total <= COUNTS_READ_OUT) return arrived.takeIf { it > 0 }
    val tenths = arrived * COUNTS_READ_OUT / total
    // Rounded up: the first count at which this tenth is full.
    return ((tenths * total + COUNTS_READ_OUT - 1) / COUNTS_READ_OUT).takeIf { tenths > 0 }
}

/**
 * The chapters a search for a number or a name finds, in reading order; the chapter with exactly
 * that number comes first.
 *
 * @param kindNames the words for a prologue and the other named parts, by kind.
 */
fun chaptersMatching(
    chapters: List<StoryPageChapterAnswer>,
    searched: String,
    kindNames: Map<String, String>,
): List<StoryPageChapterAnswer> {
    val wanted = searched.trim().inPlainLetters()
    if (wanted.isEmpty()) return chapters
    return chapters.filter { chapter ->
        val names = listOfNotNull(chapter.title, kindNames[chapter.kind])
        chapter.shownNumber.startsWith(wanted) || names.any { wanted in it.inPlainLetters() }
    }.sortedBy { it.shownNumber != wanted }
}

/** The number the reader sees before the chapter's name. */
private val StoryPageChapterAnswer.shownNumber: String get() = (kindNumber ?: number).toString()

/**
 * Keeps the choices while the phone turns.
 *
 * Plain texts, because the iPhone keeps nothing else.
 */
val DownloadPicksSaver: Saver<DownloadPicks, Any> = Saver(
    save = { arrayListOf(it.isWholeBook.toString(), it.chapterCode, it.format.name) },
    restore = { saved ->
        val (isWholeBook, chapterCode, format) = saved as List<*>
        DownloadPicks(isWholeBook == "true", chapterCode as String, BookFormat.valueOf(format as String))
    },
)

/**
 * Keeps the phase while the phone turns: work that was running starts again from its first
 * chapter, and a finished file stays ready. After a fault the reader stands at the choices.
 */
val DownloadPhaseSaver: Saver<DownloadPhase, Any> = Saver(
    save = { phase ->
        when (phase) {
            is DownloadPhase.Ready -> with(phase.file) { arrayListOf(READY, name, path.toString(), kind.ending) }
            DownloadPhase.Making -> arrayListOf(MAKING)
            else -> arrayListOf(CHOOSING)
        }
    },
    restore = { saved ->
        val parts = (saved as List<*>).map { it as String }
        when (parts.first()) {
            READY -> DownloadPhase.Ready(BookFile(parts[1], parts[2].toPath(), BookFormat.entries.first { it.ending == parts[3] }))
            MAKING -> DownloadPhase.Making
            else -> DownloadPhase.Choosing
        }
    },
)

private const val READY = "ready"
private const val MAKING = "making"
private const val CHOOSING = "choosing"
