/*
 * What only the phone can do with a downloaded classic or another file it made (S1-E16-32,
 * S1-E16-39): keep it in its temporary folder, turn a picture into a JPEG and open its own windows
 * to open, save or share the file.
 * Who calls it: ClassicBookMaker, BookCover, the Download dialog of a story's page and the quote
 * card's window.
 * What it calls next: androidMain and iosMain, one answer per platform.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.ImageBitmap
import okio.Path

/** How a save ended. A reader who closes the window without saving gets no answer. */
enum class BookSaveOutcome { SAVED, NOT_SAVED }

/**
 * The phone's windows for a finished file (boards B29 to B29v).
 *
 * @property hasSaveWindow whether [save] is a window of its own. On an iPhone [open] is Apple's
 *   share window, which also saves, so the dialog shows one button there.
 */
interface BookWindows {
    val hasSaveWindow: Boolean

    /**
     * Opens the file in the reading app the reader picks.
     *
     * @return false when no app on the phone opens this kind of file.
     */
    fun open(file: PhoneFile): Boolean

    /** Asks where to keep the file, starting in Downloads. Nothing is saved without a choice. */
    fun save(file: PhoneFile)
}

/**
 * The phone's windows. Call it inside the dialog that shows them, so they open above it.
 *
 * @param onSaved gets how a save ended.
 */
@Composable
expect fun rememberBookWindows(onSaved: (BookSaveOutcome) -> Unit): BookWindows

/** The temporary folder that holds the one downloaded file; the phone may clear it at any time. */
@Composable
internal expect fun bookFolder(): Path

/** The picture as a JPEG in the quality the website uses (0.9), or null when the phone can't make one. */
internal expect fun ImageBitmap.toJpeg(): ByteArray?
