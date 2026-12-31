/*
 * Keeps the one downloaded file in the app's temporary folder until the reader opens or saves it
 * (S1-E16-32).
 * Who calls it: ClassicBookMaker.
 * What it calls next: okio's file system.
 *
 * A file gets its name only when it is whole: until then it ends in ".part", and a mistake or a
 * stop takes it away. The next download clears what is here, and the phone may clear it too.
 */
package tech.ghemotoc.ui.bookfile

import okio.BufferedSink
import okio.ByteString.Companion.encodeUtf8
import okio.FileSystem
import okio.Path
import tech.ghemotoc.ui.platform.PhoneFile

/** The longest name, in bytes, that phones keep, less the room for ".part". */
private const val LONGEST_STORED_NAME = 240

/** The formats a book can be downloaded in. */
enum class BookFormat(val ending: String, val mediaType: String) {
    EPUB("epub", "application/epub+zip"),
    PDF("pdf", "application/pdf"),
}

/**
 * A finished file.
 *
 * @property name what the reader sees ("Les Miserables.epub").
 * @property path where it stands on the phone.
 */
data class BookFile(override val name: String, override val path: Path, val format: BookFormat) : PhoneFile {
    override val mediaType: String get() = format.mediaType
}

/** The folder of downloaded files. */
internal class BookShelf(private val folder: Path, private val files: FileSystem) {
    /**
     * Writes a file under its name, or leaves nothing.
     *
     * @throws okio.IOException when the phone has no room for it.
     */
    fun put(name: String, format: BookFormat, write: (BufferedSink) -> Unit): BookFile {
        // Step 1: the earlier download goes.
        files.deleteRecursively(folder)
        files.createDirectories(folder)
        val path = folder / storedName(name, format)
        val part = folder / "${path.name}.part"
        // Step 2: the new one, whole or not at all.
        try {
            files.write(part) { write(this) }
            files.atomicMove(part, path)
        } finally {
            files.delete(part)
        }
        return BookFile(name, path, format)
    }

    /** The name as the phone can keep it: a hundred letters of Hindi are three hundred bytes. */
    private fun storedName(name: String, format: BookFormat): String {
        val ending = ".${format.ending}"
        var letters = name.removeSuffix(ending)
        while (letters.encodeUtf8().size > LONGEST_STORED_NAME) letters = letters.dropLast(1)
        // Never half of a letter that takes two Kotlin characters.
        return letters.dropLastWhile { it.isHighSurrogate() }.trimEnd() + ending
    }
}
