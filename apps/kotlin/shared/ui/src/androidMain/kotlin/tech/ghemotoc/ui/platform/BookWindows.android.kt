/*
 * Android's windows for a downloaded classic, its temporary folder and its JPEG maker (S1-E16-32).
 * Who calls it: ClassicBookMaker, BookCover and the Download dialog, through commonMain.
 * What it calls next: the app that opens the file, Android's save window and the FileProvider in
 * the app's manifest, which lends one file to the app the reader picked and nothing else.
 */
package tech.ghemotoc.ui.platform

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.MediaStore
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.core.content.FileProvider
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import okio.Path
import okio.Path.Companion.toOkioPath
import tech.ghemotoc.ui.bookfile.BookFile
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException

/** The folder's name; res/xml/book_folder.xml in the app lends files from this folder only. */
private const val FOLDER = "books"

/** The end of the FileProvider's name in the app's manifest. */
private const val PROVIDER = ".books"

/** The quality of the cover's JPEG, out of 100. */
private const val JPEG_QUALITY = 90

/** Android's own windows. */
private class AndroidBookWindows(
    private val context: Context,
    private val askWhere: (BookFile) -> Unit,
) : BookWindows {
    override val hasSaveWindow = true

    override fun open(file: BookFile): Boolean {
        val address = FileProvider.getUriForFile(context, context.packageName + PROVIDER, file.path.toFile(), file.name)
        val view = Intent(Intent.ACTION_VIEW)
            .setDataAndType(address, file.format.mediaType)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        view.clipData = ClipData.newRawUri(null, address)
        return startOrTell { context.startActivity(view) }
    }

    override fun save(file: BookFile) {
        askWhere(file)
    }
}

/** Runs [start], and answers false when no app on the phone can do it. */
private fun startOrTell(start: () -> Unit): Boolean = try {
    start()
    true
} catch (_: ActivityNotFoundException) {
    false
}

/** The request for Android's save window, which opens in Downloads. */
private fun saveRequest(file: BookFile): Intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
    .addCategory(Intent.CATEGORY_OPENABLE)
    .setType(file.format.mediaType)
    .putExtra(Intent.EXTRA_TITLE, file.name)
    .putExtra(DocumentsContract.EXTRA_INITIAL_URI, MediaStore.Downloads.EXTERNAL_CONTENT_URI)

/** Copies the file to the place the reader picked, or takes the half copy away. */
private suspend fun copyTo(context: Context, source: File, place: Uri): BookSaveOutcome = withContext(Dispatchers.IO) {
    try {
        val target = context.contentResolver.openOutputStream(place, "wt") ?: throw IOException("The place can't be written to")
        target.use { out -> source.inputStream().use { it.copyTo(out) } }
        BookSaveOutcome.SAVED
    } catch (_: IOException) {
        // The place is full, or the temporary file is gone. An empty file there would look like the book.
        runCatching { DocumentsContract.deleteDocument(context.contentResolver, place) }
        BookSaveOutcome.NOT_SAVED
    }
}

/** Android's windows. */
@Composable
actual fun rememberBookWindows(onSaved: (BookSaveOutcome) -> Unit): BookWindows {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val tellSaved by rememberUpdatedState(onSaved)
    // Android may close the app behind the save window, so the file's place outlives the screen.
    val waiting = rememberSaveable { mutableStateOf<String?>(null) }
    val window = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { answer ->
        val source = waiting.value
        val place = answer.data?.data
        waiting.value = null
        if (answer.resultCode == Activity.RESULT_OK && source != null && place != null) {
            scope.launch { tellSaved(copyTo(context, File(source), place)) }
        }
    }
    return remember(context, window) {
        AndroidBookWindows(context) { file ->
            waiting.value = file.path.toString()
            if (!startOrTell { window.launch(saveRequest(file)) }) tellSaved(BookSaveOutcome.NOT_SAVED)
        }
    }
}

/** A folder in the app's cache, which no other app can read. */
@Composable
internal actual fun bookFolder(): Path = File(LocalContext.current.cacheDir, FOLDER).toOkioPath()

/** Android's own JPEG maker. A picture that lives on the graphics chip is copied first. */
internal actual fun ImageBitmap.toJpeg(): ByteArray? {
    val picture = asAndroidBitmap().copy(Bitmap.Config.ARGB_8888, false) ?: return null
    val bytes = ByteArrayOutputStream()
    return if (picture.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, bytes)) bytes.toByteArray() else null
}
