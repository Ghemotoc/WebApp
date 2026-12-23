/*
 * Notes kept on an Android phone (APPS-HUB-5). They leave the phone neither in a backup nor in a
 * move to a new phone (androidApp's data_extraction_rules.xml).
 * Who calls it: shared screens, through rememberDeviceNotes().
 * What it calls next: Android's SharedPreferences.
 */
package tech.ghemotoc.ui.platform

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext

/** The file the notes are in, private to the app. */
private const val NOTES_FILE = "device-notes"

/** Notes in SharedPreferences; a write goes to disk in the background. */
private class PreferenceNotes(private val preferences: SharedPreferences) : DeviceNotes {
    override fun read(name: String): String? = preferences.getString(name, null)

    override fun write(name: String, text: String?) = preferences.edit().putString(name, text).apply()
}

/** This phone's own notes. */
@Composable
actual fun rememberDeviceNotes(): DeviceNotes {
    // The app's context, not the screen's: the notes outlive the screen.
    val context = LocalContext.current.applicationContext
    return remember(context) { PreferenceNotes(context.getSharedPreferences(NOTES_FILE, Context.MODE_PRIVATE)) }
}
