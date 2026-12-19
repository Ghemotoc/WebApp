/*
 * Reads the phone's own "reduce motion" setting (APPS-ANDROID-8).
 * Who calls it: LoadingPlaceholder, to stop the skeleton's wave.
 * What it calls next: Android's Remove animations setting (androidMain) or iOS's Reduce Motion
 * (iosMain). Compose Multiplatform has no shared API for it, so each platform answers itself.
 *
 * Accessibility baseline (Morgan, 2025): motion is decoration, and the phone's setting wins.
 * The website does the same with prefers-reduced-motion (src/styles/index.css, .skeleton).
 */
package tech.ghemotoc.ui.state

import androidx.compose.runtime.Composable

/** True when the phone asks apps to keep still (Android: Remove animations; iOS: Reduce Motion). */
@Composable
expect fun systemReducesMotion(): Boolean
