/*
 * Android's PDF maker for the tests (S1-E16-41): Robolectric has none, so every page is drawn as a
 * picture instead, which a person can look at too.
 *
 * What the real PDF holds is checked on emulators and by the iPhone job (S1-E16-32).
 * Who calls it: Robolectric, for the tests that name it in @Config(shadows).
 * What it calls next: nothing.
 */
package tech.ghemotoc.android.pictures

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.pdf.PdfDocument
import java.io.File
import java.io.OutputStream
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements

/** Pixels for each point of a page: enough to read the words. */
private const val SHARPNESS = 2

/** The phone's plain form of a PDF, with [pageCount] pages that hold nothing. */
private fun emptyPdf(pageCount: Int): String {
    val firstPage = 3
    val children = (0..<pageCount).joinToString(" ") { "${firstPage + it} 0 R" }
    val objects = listOf("<</Type /Catalog /Pages 2 0 R>>", "<</Type /Pages /Count $pageCount /Kids [$children]>>") +
        List(pageCount) { "<</Type /Page /Parent 2 0 R /MediaBox [0 0 596 842]>>" }
    val file = StringBuilder("%PDF-1.4\n")
    val addresses = objects.mapIndexed { place, content ->
        file.length.also { file.append("${place + 1} 0 obj\n$content\nendobj\n") }
    }
    val table = file.length
    file.append("xref\n0 ${objects.size + 1}\n0000000000 65535 f \n")
    addresses.forEach { file.append("${it.toString().padStart(10, '0')} 00000 n \n") }
    return file.append("trailer\n<</Size ${objects.size + 1} /Root 1 0 R>>\nstartxref\n$table\n%%EOF").toString()
}

/** The native half of PdfDocument. */
@Implements(PdfDocument::class)
class DrawnPdf {
    @Implementation
    protected fun nativeCreateDocument(): Long {
        pages.clear()
        return 1L
    }

    @Implementation
    protected fun nativeFinishPage(document: Long) = Unit

    @Implementation
    protected fun nativeWriteTo(document: Long, output: OutputStream, chunk: ByteArray) =
        output.write(emptyPdf(pages.size).toByteArray(Charsets.ISO_8859_1))

    @Implementation
    protected fun nativeClose(document: Long) = Unit

    companion object {
        /** The pages of the newest document. */
        private val pages = mutableListOf<Bitmap>()

        /** The PDF's page draws on these canvases without knowing them, so they must outlive it. */
        private val canvases = mutableListOf<Canvas>()

        @Implementation
        @JvmStatic
        @Suppress("LongParameterList")
        protected fun nativeStartPage(document: Long, width: Int, height: Int, left: Int, top: Int, right: Int, bottom: Int): Long {
            val page = Bitmap.createBitmap(width * SHARPNESS, height * SHARPNESS, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(page).apply {
                drawColor(Color.WHITE)
                scale(SHARPNESS.toFloat(), SHARPNESS.toFloat())
            }
            pages.add(page)
            canvases.add(canvas)
            return Canvas::class.java.getDeclaredMethod("getNativeCanvasWrapper").apply { isAccessible = true }.invoke(canvas) as Long
        }

        /** Saves the pages of the newest document beside the other pictures. @return how many there are. */
        fun savePages(name: String): Int {
            pages.forEachIndexed { place, page ->
                File("build/screen-pictures/$name-${place + 1}.png").apply { parentFile.mkdirs() }.outputStream().use {
                    page.compress(Bitmap.CompressFormat.PNG, 100, it)
                }
            }
            return pages.size
        }
    }
}
