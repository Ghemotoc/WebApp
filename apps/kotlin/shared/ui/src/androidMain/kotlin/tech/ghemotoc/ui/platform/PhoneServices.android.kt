/*
 * Android's share menu, language names and blur (APPS-HUB-2).
 * Who calls it: shared screens, through the expect functions in commonMain.
 * What it calls next: Android's Sharesheet, java.util.Locale and the Android version.
 */
package tech.ghemotoc.ui.platform

import android.content.Intent
import android.os.Build
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import java.util.Locale

/** Android's Sharesheet. */
@Composable
actual fun rememberShareText(): (String) -> Unit {
    val context = LocalContext.current
    return remember(context) {
        { text ->
            val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
            context.startActivity(Intent.createChooser(send, null))
        }
    }
}

/** The name from Android's own language list; it answers the code itself for one it doesn't know. */
actual fun languageName(languageCode: String, inLanguage: String): String =
    Locale.forLanguageTag(languageCode).getDisplayLanguage(Locale.forLanguageTag(inLanguage)).ifBlank { languageCode }

/** Compose's blur needs Android 12. */
actual val canBlurPages: Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S

/** This isn't one. */
actual val isApplePhone: Boolean = false
