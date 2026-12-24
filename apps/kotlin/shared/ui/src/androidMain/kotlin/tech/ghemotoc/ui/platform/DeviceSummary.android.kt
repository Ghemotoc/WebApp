/*
 * The phone and the app's version on Android (S1-E16-22).
 * Who calls it: the Report a bug window, through the expect function in commonMain.
 * What it calls next: the system's own facts about this kind of phone.
 */
package tech.ghemotoc.ui.platform

import android.os.Build
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import tech.ghemotoc.core.GhemotocBrand

/** Model, system and app, such as "Pixel 9 · Android 16 · ghemotoc 1.0.2". */
@Composable
actual fun rememberDeviceSummary(): String {
    val context = LocalContext.current
    return remember(context) {
        val version = context.packageManager.getPackageInfo(context.packageName, 0).versionName.orEmpty()
        listOf(Build.MODEL, "Android ${Build.VERSION.RELEASE}", "${GhemotocBrand.productName} $version".trim())
            .filter { it.isNotBlank() }
            .joinToString(" · ")
    }
}
