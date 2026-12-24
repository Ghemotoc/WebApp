/*
 * The email app on Android (S1-E16-21).
 * Who calls it: the pages that say an email is on its way, through the expect function in commonMain.
 * What it calls next: the app the person picked for email. The app's manifest lists the question
 * under <queries>, because Android 11 and later hide other apps from one that doesn't.
 */
package tech.ghemotoc.ui.platform

import android.content.Intent
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext

/** The email app as it opens from the home screen, never a new message. */
@Composable
actual fun rememberOpenEmailApp(): (() -> Unit)? {
    val context = LocalContext.current
    return remember(context) {
        val inbox = Intent.makeMainSelectorActivity(Intent.ACTION_MAIN, Intent.CATEGORY_APP_EMAIL)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val question = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_APP_EMAIL)
        if (question.resolveActivity(context.packageManager) == null) null else ({ context.startActivity(inbox) })
    }
}
