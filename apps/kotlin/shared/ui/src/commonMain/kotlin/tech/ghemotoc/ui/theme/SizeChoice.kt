/*
 * Picks a size for the window and for the system (S1-E16-16).
 * Who calls it: GhemotocSizes.kt, generated from contracts/app-sizes.json, for a name whose value
 * differs by width or between iPhone and Android.
 * What it calls next: windowSize() in WindowShape.kt, and runsOnIphone in androidMain and iosMain.
 *
 * The rule looks at the window, never at the device (Robert, 16 Dec 2026): half a tablet's screen
 * takes the phone's sizes.
 */
package tech.ghemotoc.ui.theme

import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.DpSize
import tech.ghemotoc.ui.components.windowSize

/** The three widths a size can differ by. */
enum class WindowWidth { PHONE, SMALL_TABLET, TABLET }

/** True in the iPhone and iPad app, false in the Android app. */
internal expect val runsOnIphone: Boolean

/** Says which of the three a [window] is. A low one is a phone held sideways, however wide it is. */
fun windowWidthOf(window: DpSize): WindowWidth = when {
    window.height < GhemotocFixed.tabletFromHeight -> WindowWidth.PHONE
    window.width >= GhemotocFixed.tabletFrom -> WindowWidth.TABLET
    window.width >= GhemotocFixed.smallTabletFrom -> WindowWidth.SMALL_TABLET
    else -> WindowWidth.PHONE
}

/** True when the window takes the phone's sizes. */
@Composable
internal fun isPhoneWindow(): Boolean = windowWidthOf(windowSize()) == WindowWidth.PHONE

/** The value for the window as it is now; it changes when the phone turns or a foldable opens. */
@Composable
internal fun <Value> forWindow(phone: Value, smallTablet: Value, tablet: Value): Value =
    when (windowWidthOf(windowSize())) {
        WindowWidth.PHONE -> phone
        WindowWidth.SMALL_TABLET -> smallTablet
        WindowWidth.TABLET -> tablet
    }

/** The value for the system the app runs on. */
internal fun <Value> forSystem(iphone: Value, android: Value): Value = if (runsOnIphone) iphone else android
