/*
 * Makes the PDF of a Story Atlas (S1-E16-41; board W01; the website's
 * src/features/atlas/lib/makeAtlasPdf.ts).
 * Who calls it: AtlasDownloadWindow.
 * What it calls next: OwnDataRepository.atlas(), atlasFile(), OwnFileWriter and BookShelf.
 */
package tech.ghemotoc.ui.ownfiles

import okio.IOException
import tech.ghemotoc.data.AtlasBooks
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.OwnDataRepository
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.BookShelf
import tech.ghemotoc.ui.stories.NO_BREAK_SPACE

/** The database's word for "this account can't download an Atlas at the moment". */
private const val NOT_OPEN_HINT = "premium"

/**
 * Makes the file.
 *
 * @property today the date in the file's name ("28 December 2026").
 * @property atlasWord "Atlas", in the interface language.
 */
internal class AtlasDownloadMaker(
    private val ownData: OwnDataRepository,
    private val words: FileWords,
    private val shelf: BookShelf,
    private val atlasWord: String,
    private val today: String,
) {
    private val writer = OwnFileWriter(ownData)

    /** Cancelling the coroutine stops the work and leaves no half file. */
    suspend fun make(storySlug: String, isWholeSeries: Boolean, writerName: String, choice: AtlasChoice): FileResult {
        // Step 1: the plans as they are saved now.
        val books = when (val answer = ownData.atlas(storySlug, isWholeSeries)) {
            is DataResult.Success -> answer.value
            is DataResult.Failure -> return FileResult.NotMade(if (answer.hint == NOT_OPEN_HINT) FileFault.NOT_OPEN else faultOf(answer.problem))
        }
        // Step 2: the file, with its pictures.
        val file = atlasFile(books, writerName, choice, words)
        val bytes = writer.pdf(file, picturesOf(books, file, choice)) ?: return FileResult.NotMade(FileFault.NO_PDF)
        // Step 3: the file on the phone.
        val title = books.seriesName?.takeIf { isWholeSeries } ?: books.books.first().title
        return try {
            FileResult.Made(shelf.put(atlasFileName(title, atlasWord, today), OwnFormat.PDF) { it.write(bytes) })
        } catch (_: IOException) {
            // The phone is full, or its temporary folder is closed to the app.
            FileResult.NotMade(FileFault.NOT_MADE)
        }
    }

    /** The characters' pictures by the character's ID, and the pictures the entries show. */
    private suspend fun picturesOf(books: AtlasBooks, file: OwnFile, choice: AtlasChoice): Map<String, BookPicture> {
        val inTheText = books.books.map { writer.picturesOf(listOf(file), it.tables) }.fold(emptyMap<String, BookPicture>()) { all, some -> all + some }
        if (!choice.hasPictures || AtlasPart.CAST !in choice.parts) return inTheText
        val faces = books.books.flatMap { it.pictures.entries }.distinctBy { it.key }.mapNotNull { (characterId, answer) ->
            val bucket = answer.bucket ?: return@mapNotNull null
            val path = answer.path ?: return@mapNotNull null
            writer.picture(bucket, path, isSquare = true)?.let { characterId to it }
        }
        return inTheText + faces
    }
}

/** "The lift Atlas 28 December 2026.pdf", with plain spaces: a search on a computer misses the unbroken ones of a date. */
fun atlasFileName(title: String, atlasWord: String, today: String): String =
    "${fileNameFrom("$title $atlasWord ${today.replace(NO_BREAK_SPACE, ' ')}")}.${OwnFormat.PDF.ending}"
