/*
 * Android's photo picker, and its picture maker (S1-E16-35).
 * Who calls it: the cover screens, through commonMain.
 * What it calls next: PickVisualMedia, which needs no permission; ImageDecoder on Android 9 and
 * later, BitmapFactory before.
 */
package tech.ghemotoc.ui.platform

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts.PickVisualMedia
import androidx.annotation.RequiresApi
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.platform.LocalContext
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import tech.ghemotoc.data.ReadyPicture
import java.io.ByteArrayOutputStream
import java.io.IOException

/** Android's window. */
@Composable
actual fun rememberPhotoPicker(onPicked: (PickedPhoto) -> Unit): () -> Unit {
    val context = LocalContext.current.applicationContext
    val scope = rememberCoroutineScope()
    val tellPicked by rememberUpdatedState(onPicked)
    val window = rememberLauncherForActivityResult(PickVisualMedia()) { address ->
        if (address != null) scope.launch { tellPicked(withContext(Dispatchers.IO) { ready(context, address) }) }
    }
    return { window.launch(PickVisualMediaRequest(PickVisualMedia.ImageOnly)) }
}

/** Reads the photo, turns it the right way up, makes it smaller and writes it as a new JPEG. */
private fun ready(context: Context, address: Uri): PickedPhoto = try {
    val photo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) decoded(context, address) else decodedBefore9(context, address)
    val jpeg = photo?.let { smallJpeg(onWhite(it)) }
    if (jpeg == null) PickedPhoto.NotReadable else PickedPhoto.Ready(ReadyPicture(jpeg, "photo"))
} catch (_: IOException) {
    PickedPhoto.NotReadable
} catch (_: SecurityException) {
    // The app that holds the photo took its loan back.
    PickedPhoto.NotReadable
} catch (_: OutOfMemoryError) {
    PickedPhoto.NotReadable
}

/** ImageDecoder turns the photo by itself and reads HEIC as well. */
@RequiresApi(Build.VERSION_CODES.P)
private fun decoded(context: Context, address: Uri): Bitmap =
    ImageDecoder.decodeBitmap(ImageDecoder.createSource(context.contentResolver, address)) { decoder, info, _ ->
        val (width, height) = sentSize(info.size.width, info.size.height)
        decoder.setTargetSize(width, height)
        // A picture on the graphics chip can't be drawn on another one.
        decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
    }

/** The older way: read a smaller one, then turn it as the camera noted. */
private fun decodedBefore9(context: Context, address: Uri): Bitmap? {
    val files = context.contentResolver
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    files.openInputStream(address)?.use { BitmapFactory.decodeStream(it, null, bounds) }
    if (bounds.outWidth <= 0) return null
    // Halving while reading saves memory; the exact size follows.
    val half = BitmapFactory.Options()
    half.inSampleSize = Integer.highestOneBit(maxOf(1, maxOf(bounds.outWidth, bounds.outHeight) / LONGEST_SIDE))
    val read = files.openInputStream(address)?.use { BitmapFactory.decodeStream(it, null, half) } ?: return null
    val (width, height) = sentSize(read.width, read.height)
    val sized = Bitmap.createScaledBitmap(read, width, height, true)
    val turn = files.openInputStream(address)?.use { turnOf(ExifInterface(it)) } ?: 0f
    if (turn == 0f) return sized
    return Bitmap.createBitmap(sized, 0, 0, sized.width, sized.height, Matrix().apply { postRotate(turn) }, true)
}

/** How far the camera was turned, in degrees. */
private fun turnOf(notes: ExifInterface): Float =
    when (notes.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
        ExifInterface.ORIENTATION_ROTATE_90 -> 90f
        ExifInterface.ORIENTATION_ROTATE_180 -> 180f
        ExifInterface.ORIENTATION_ROTATE_270 -> 270f
        else -> 0f
    }

/** A JPEG has no see-through parts; they become white instead of black. */
internal fun onWhite(photo: Bitmap): Bitmap {
    if (!photo.hasAlpha()) return photo
    val page = Bitmap.createBitmap(photo.width, photo.height, Bitmap.Config.ARGB_8888)
    Canvas(page).apply {
        drawColor(Color.WHITE)
        drawBitmap(photo, 0f, 0f, null)
    }
    return page
}

/** The best JPEG that is small enough, or null. */
private fun smallJpeg(photo: Bitmap): ByteArray? = jpegQualities.firstNotNullOfOrNull { quality ->
    val bytes = ByteArrayOutputStream()
    val isWritten = photo.compress(Bitmap.CompressFormat.JPEG, quality, bytes)
    bytes.toByteArray().takeIf { isWritten && it.size <= HEAVIEST_PICTURE }
}
