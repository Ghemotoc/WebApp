/*
 * Turns an OwnFile into the bytes of a Word file or a PDF, with its pictures (S1-E16-41; the
 * website's src/features/data-export/lib/runDataExport.ts).
 * Who calls it: StoryDownloadMaker, AtlasDownloadMaker and DataCopyMaker.
 * What it calls next: writeWord(), writeOwnPdf() and OwnDataRepository for the pictures.
 */
package tech.ghemotoc.ui.ownfiles

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.withContext
import okio.Buffer
import okio.ByteString
import okio.IOException
import okio.ByteString.Companion.toByteString
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.OwnDataRepository
import tech.ghemotoc.data.OwnTables
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.FileKind
import tech.ghemotoc.ui.bookfile.bookFonts
import tech.ghemotoc.ui.bookfile.pdf.BookPdfResult
import tech.ghemotoc.ui.bookfile.pdf.PdfSheet
import tech.ghemotoc.ui.bookfile.pdf.newPdfPaper
import tech.ghemotoc.ui.platform.pictureForFile
import tech.ghemotoc.ui.theme.GhemotocLightColors

/** The longest side of a picture in a file: sharp on paper at the width of a page. */
private const val FILE_PICTURE_SIDE = 1200

/** The formats a story can be downloaded in. */
enum class OwnFormat(override val ending: String, override val mediaType: String) : FileKind {
    WORD("docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
    PDF("pdf", "application/pdf"),
    MARKDOWN("md", "text/markdown"),
}

/** Writes the member's own files, away from the screen's own thread. */
internal class OwnFileWriter(private val ownData: OwnDataRepository) {
    /** The Word file. */
    suspend fun word(file: OwnFile, pictures: Map<String, BookPicture>): ByteString = withContext(Dispatchers.Default) {
        Buffer().also { writeWord(file, pictures, it) }.readByteString()
    }

    /**
     * The PDF, or null when this phone can't make it: its fonts miss a letter, or it wrote a file
     * of a form PdfFinish.kt doesn't know. The Word file holds the same text.
     *
     * A stop is looked for before each paragraph, because a long story takes seconds.
     */
    suspend fun pdf(file: OwnFile, pictures: Map<String, BookPicture>): ByteString? {
        val fonts = bookFonts()
        return withContext(Dispatchers.Default) {
            val job = currentCoroutineContext()
            try {
                val paper = newPdfPaper(fonts, PdfSheet.A4)
                val result = writeOwnPdf(file, pictures, GhemotocBrand.productName, GhemotocLightColors.meta, paper) { job.ensureActive() }
                (result as? BookPdfResult.Made)?.bytes?.toByteString()
            } catch (_: IOException) {
                null
            }
        }
    }

    /** The pictures that [files] show, by their ID. One that can't be read is left out; its words stand there. */
    suspend fun picturesOf(files: List<OwnFile>, tables: OwnTables): Map<String, BookPicture> {
        val shown = files.flatMap { it.pictureIds }.toSet()
        return tables.pictures.filter { it.id.lowercase() in shown }
            .mapNotNull { row -> picture(row.bucket, row.path)?.let { row.id.lowercase() to it } }
            .toMap()
    }

    /** One picture, ready for a file, or null. @param isSquare for a character's face. */
    suspend fun picture(bucket: String, path: String, isSquare: Boolean = false): BookPicture? {
        val bytes = ownData.picture(bucket, path) ?: return null
        return withContext(Dispatchers.Default) { pictureForFile(bytes, FILE_PICTURE_SIDE, isSquare) }
    }
}
