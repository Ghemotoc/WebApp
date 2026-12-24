/*
 * The iPhone's share sheet, language and country names and blur (APPS-HUB-2; S1-E16-30).
 * Who calls it: shared screens, through the expect functions in commonMain.
 * What it calls next: UIKit's UIActivityViewController and Foundation's NSLocale.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.uikit.LocalUIViewController
import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSLocale
import platform.Foundation.NSLocaleCountryCode
import platform.Foundation.NSLocaleIdentifier
import platform.Foundation.NSMakeRange
import platform.Foundation.NSString
import platform.Foundation.compare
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

/** The name from Apple's own country list. */
actual fun countryName(countryCode: String, inLanguage: String): String =
    NSLocale(localeIdentifier = inLanguage).displayNameForKey(NSLocaleCountryCode, value = countryCode) ?: countryCode

/** Apple's own order for the language. */
@Suppress("CAST_NEVER_SUCCEEDS") // A Kotlin String is an NSString on an iPhone; the compiler can't tell.
@OptIn(ExperimentalForeignApi::class)
actual fun alphabetOf(language: String): Comparator<String> {
    val locale = NSLocale(localeIdentifier = language)
    return Comparator { first, second ->
        val name = first as NSString
        name.compare(second, options = 0u, range = NSMakeRange(0u, name.length), locale = locale).toInt()
    }
}

/** Every iPhone the app runs on can blur. */
actual val canBlurPages: Boolean = true

/** This is one. */
actual val isApplePhone: Boolean = true
