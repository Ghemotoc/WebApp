/*
 * The look and language of the app on an iPhone (S1-E16-22).
 * Who calls it: Settings › Appearance and Language.
 * What it calls next: UserDefaults, where ContentView.swift reads the look and puts it on the whole
 * app, Apple's tab bar included; and Apple's Settings page for the app, which has its language.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import platform.Foundation.NSLocale
import platform.Foundation.NSURL
import platform.Foundation.NSUserDefaults
import platform.Foundation.preferredLanguages
import platform.UIKit.UIApplication
import platform.UIKit.UIApplicationOpenSettingsURLString
import tech.ghemotoc.core.rules.appLanguageFor

/** The same name as in ContentView.swift. */
private const val LOOK = "app-look"

/** The look kept in UserDefaults; the language belongs to Apple's Settings. */
private class IphoneAppChoices : AppChoices {
    private val kept = NSUserDefaults.standardUserDefaults
    private var picked by mutableStateOf(LookChoice.of(kept.stringForKey(LOOK)))

    override val look: LookChoice get() = picked

    override val language: String? = null

    override val phoneLanguage: String get() = appLanguageFor(NSLocale.preferredLanguages.map { it.toString() })

    override fun pickLook(look: LookChoice) {
        picked = look
        // No text means "like the phone": SwiftUI watches this name and follows at once.
        val key = look.key
        if (key == null) kept.removeObjectForKey(LOOK) else kept.setObject(key, forKey = LOOK)
    }

    override fun pickLanguage(language: String?) {
        val address = NSURL.URLWithString(UIApplicationOpenSettingsURLString) ?: return
        UIApplication.sharedApplication.openURL(address, options = emptyMap<Any?, Any>(), completionHandler = null)
    }
}

/** This iPhone's choices. */
@Composable
actual fun rememberAppChoices(): AppChoices = remember { IphoneAppChoices() }
