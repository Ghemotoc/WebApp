/*
 * Android's Sharesheet for a file the app made (S1-E16-39), and the address it is lent under.
 * Who calls it: shared screens, through commonMain, and BookWindows.android.kt.
 * What it calls next: the FileProvider in the app's manifest, which lends one file to the app the
 * reader picked and nothing else.
 */
package tech.ghemotoc.ui.platform

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import androidx.core.content.FileProvider

/** The end of the FileProvider's name in the app's manifest. */
private const val PROVIDER = ".books"

/** The address another app reads [file] at, once an Intent gives it leave to. */
internal fun Context.lentAddress(file: PhoneFile): Uri =
    FileProvider.getUriForFile(this, packageName + PROVIDER, file.path.toFile(), file.name)

/** Android's Sharesheet. It also shows the picture, because the address stands in the clip. */
@Composable
actual fun rememberShareFile(): (PhoneFile) -> Unit {
    val context = LocalContext.current
    return remember(context) {
        { file ->
            val address = context.lentAddress(file)
            val send = Intent(Intent.ACTION_SEND)
                .setType(file.mediaType)
                .putExtra(Intent.EXTRA_STREAM, address)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            send.clipData = ClipData.newRawUri(null, address)
            context.startActivity(Intent.createChooser(send, null))
        }
    }
}
