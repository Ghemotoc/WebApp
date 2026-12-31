/*
 * A file the app made on the phone, and the phone's share window for it (S1-E16-39): a downloaded
 * classic, a quote card and the like.
 * Who calls it: QuoteCardWindow; BookWindows takes the same kind of file.
 * What it calls next: androidMain and iosMain, one answer per platform.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okio.FileSystem
import okio.IOException
import okio.Path

/**
 * A finished file in the app's temporary folder ([bookFolder]).
 *
 * @property name what the reader sees ("quote-card.jpg").
 * @property path where it stands on the phone.
 * @property mediaType what kind of file it is ("image/jpeg").
 */
interface PhoneFile {
    val name: String
    val path: Path
    val mediaType: String
}

/**
 * Opens the phone's share menu for a file, so it goes to whichever app the reader picks. Call it
 * inside the window that uses it, so the menu opens above it.
 *
 * @return a function that shares the file it is given.
 */
@Composable
expect fun rememberShareFile(): (PhoneFile) -> Unit

/**
 * Writes a file the app made to [folder], over an older one of the same name.
 *
 * @return where it is, or null when the phone is full or closes its folder to the app.
 */
internal suspend fun writeFile(folder: Path, name: String, bytes: ByteArray): Path? = withContext(Dispatchers.Default) {
    val path = folder / name
    try {
        FileSystem.SYSTEM.createDirectories(folder)
        FileSystem.SYSTEM.write(path) { write(bytes) }
        path
    } catch (_: IOException) {
        null
    }
}
