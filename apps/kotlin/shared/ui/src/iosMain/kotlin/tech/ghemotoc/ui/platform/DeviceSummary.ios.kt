/*
 * The phone and the app's version on an iPhone or iPad (S1-E16-22).
 * Who calls it: the Report a bug window, through the expect function in commonMain.
 * What it calls next: UIDevice and the app's own Info.plist.
 */
package tech.ghemotoc.ui.platform

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import platform.Foundation.NSBundle
import platform.UIKit.UIDevice
import tech.ghemotoc.core.GhemotocBrand

/** Model, system and app, such as "iPhone · iOS 26.2 · ghemotoc 1.0.2". */
@Composable
actual fun rememberDeviceSummary(): String = remember {
    val device = UIDevice.currentDevice
    val version = NSBundle.mainBundle.objectForInfoDictionaryKey("CFBundleShortVersionString") as? String
    listOf(device.model, "${device.systemName} ${device.systemVersion}", "${GhemotocBrand.productName} ${version.orEmpty()}".trim())
        .joinToString(" · ")
}
