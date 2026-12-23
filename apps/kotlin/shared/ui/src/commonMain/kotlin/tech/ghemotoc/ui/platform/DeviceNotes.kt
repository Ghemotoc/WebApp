/*
 * Small pieces of text the app keeps on this phone only (APPS-HUB-5): the last few searches,
 * and a forum thread that isn't posted yet (S1-E16-24).
 * Who calls it: SearchScreen, for RecentSearches; NewThreadWindow, for ThreadDrafts.
 * What it calls next: androidMain and iosMain, one store per platform.
 *
 * Never put a password, a sign-in or a story here: the store isn't encrypted. A draft says whose it is.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable

/** Text kept under a name. */
interface DeviceNotes {
    /** The text kept under [name], or null when there is none. */
    fun read(name: String): String?

    /** Keeps [text] under [name], in place of what was there; null takes it away. */
    fun write(name: String, text: String?)
}

/** This phone's own notes. */
@Composable
expect fun rememberDeviceNotes(): DeviceNotes
