/*
 * Notes kept on an iPhone or iPad (APPS-HUB-5).
 * Who calls it: shared screens, through rememberDeviceNotes().
 * What it calls next: Apple's NSUserDefaults, which PrivacyInfo.xcprivacy already declares.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import platform.Foundation.NSUserDefaults

/** Notes in the app's own NSUserDefaults. */
internal object DefaultsNotes : DeviceNotes {
    override fun read(name: String): String? = NSUserDefaults.standardUserDefaults.stringForKey(name)

    override fun write(name: String, text: String?) {
        val defaults = NSUserDefaults.standardUserDefaults
        if (text == null) defaults.removeObjectForKey(name) else defaults.setObject(text, forKey = name)
    }
}

/** This phone's own notes. */
@Composable
actual fun rememberDeviceNotes(): DeviceNotes = DefaultsNotes
