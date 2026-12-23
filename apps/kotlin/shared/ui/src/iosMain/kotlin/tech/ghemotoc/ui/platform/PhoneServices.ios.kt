/*
 * The iPhone's share sheet, language names and blur (APPS-HUB-2).
 * Who calls it: shared screens, through the expect functions in commonMain.
 * What it calls next: UIKit's UIActivityViewController and Foundation's NSLocale.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.uikit.LocalUIViewController
import platform.Foundation.NSLocale
import platform.Foundation.NSLocaleIdentifier
import platform.UIKit.UIActivityViewController
import platform.UIKit.popoverPresentationController

/** Apple's share sheet. */
@Composable
actual fun rememberShareText(): (String) -> Unit {
    val screen = LocalUIViewController.current
    return remember(screen) {
        { text ->
            val sheet = UIActivityViewController(activityItems = listOf(text), applicationActivities = null)
            // An iPad shows the sheet as a pop-over and stops the app when it has nothing to hang from.
            sheet.popoverPresentationController?.sourceView = screen.view
            screen.presentViewController(sheet, animated = true, completion = null)
        }
    }
}

/** The name from Apple's own language list. */
actual fun languageName(languageCode: String, inLanguage: String): String =
    NSLocale(localeIdentifier = inLanguage).displayNameForKey(NSLocaleIdentifier, value = languageCode) ?: languageCode

/** Every iPhone the app runs on can blur. */
actual val canBlurPages: Boolean = true

/** This is one. */
actual val isApplePhone: Boolean = true
