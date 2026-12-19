/*
 * iOS's answer to systemReducesMotion() (APPS-ANDROID-8).
 * Who calls it: LoadingPlaceholder, through the expect function in commonMain.
 * What it calls next: UIKit's accessibility setting.
 */
package tech.ghemotoc.ui.state

import androidx.compose.runtime.Composable
import platform.UIKit.UIAccessibilityIsReduceMotionEnabled

/** True when Settings › Accessibility › Motion › Reduce Motion is on. */
@Composable
actual fun systemReducesMotion(): Boolean = UIAccessibilityIsReduceMotionEnabled()
