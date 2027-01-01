/*
 * Reads the chapters of a book a few at a time, each with its whole text or not at all (S1-E16-32;
 * the website's src/features/classic-download/lib/readChapters.ts).
 * Who calls it: ClassicDownloadRepository.
 * What it calls next: the read function it is given.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.sync.withPermit
import tech.ghemotoc.core.api.ChapterAnswer

/** How many chapters are asked for at once: quick for the reader, gentle on the database. */
private const val CHAPTERS_AT_ONCE = 4

/** The rest, in milliseconds, before a chapter that didn't arrive is asked for once more. */
private const val REST_BEFORE_SECOND_TRY = 1_500L

/** The answers a second try can't change. */
private val lastingProblems =
    setOf(DataProblem.NotFound, DataProblem.NotInTheApp, DataProblem.NotAllowed, DataProblem.SignedOut)

/** Ends the reading: one chapter missing means no file, so the others stop asking. */
private class ChapterStop(val chapterNumber: Int, val problem: DataProblem?) : Exception()

/**
 * Reads every chapter. Cancelling the coroutine stops it.
 *
 * @param codes the chapters' codes, in order.
 * @param read reads one chapter by its code.
 * @param onArrived gets how many have arrived, after each one.
 * @return the chapters in the same order, or where the reading stopped.
 */
internal suspend fun readWholeChapters(
    codes: List<String>,
    read: suspend (String) -> DataResult<ChapterReading>,
    onArrived: (Int) -> Unit,
): WholeChapters = try {
    val places = Semaphore(CHAPTERS_AT_ONCE)
    val counting = Mutex()
    var arrived = 0
    // coroutineScope stops the other chapters when one of them ends the reading.
    val chapters = coroutineScope {
        codes.mapIndexed { index, code ->
            async {
                val chapter = places.withPermit { wholeChapter(index + 1, readWithSecondTry { read(code) }) }
                counting.withLock { onArrived(++arrived) }
                chapter
            }
        }.awaitAll()
    }
    WholeChapters.Arrived(chapters)
} catch (stop: ChapterStop) {
    WholeChapters.StoppedAt(stop.chapterNumber, stop.problem)
}

/** Reads one chapter; a dropped connection gets one more try. */
private suspend fun readWithSecondTry(read: suspend () -> DataResult<ChapterReading>): DataResult<ChapterReading> {
    val first = read()
    if (first !is DataResult.Failure || first.problem in lastingProblems) return first
    delay(REST_BEFORE_SECOND_TRY)
    return read()
}

/** The chapter, when the reader got all of it. */
private fun wholeChapter(chapterNumber: Int, reading: DataResult<ChapterReading>): ChapterAnswer {
    if (reading is DataResult.Failure) throw ChapterStop(chapterNumber, reading.problem)
    val chapter = ((reading as DataResult.Success).value as? ChapterReading.Open)?.chapter
    if (chapter == null || !chapter.isWhole) throw ChapterStop(chapterNumber, problem = null)
    return chapter
}

/** False for a teaser, a question in front of the text or a notice in its place. */
private val ChapterAnswer.isWhole: Boolean
    get() {
        val isHeldBack = isTeaser || appOnly == true || adultGate != null || matureGate != null
        return !isHeldBack && !body.isNullOrBlank()
    }
