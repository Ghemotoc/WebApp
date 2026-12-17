/*
 * The root of every app screen (APPS-1).
 * Who calls it: MainActivity on Android. The iPhone frame hosts each tab's TabRoot() instead
 * (iosApp, PhoneShellBridge.kt), because Apple's own tab bar is drawn in SwiftUI (ADR 0017).
 * What it calls next: layoutForWidth() in :shared:core, then the screen for that layout.
 *
 * The skeleton draws an empty page in the day page colour. Words, colours and screens come
 * from generated files (APPS-2b texts, APPS-2c theme) and the area builders; nothing here is
 * typed by hand (CLAUDE.md rule 4).
 */
package tech.ghemotoc.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import tech.ghemotoc.core.AppLayout
import tech.ghemotoc.core.layoutForWidth

/** Day page colour #FFFFFF until APPS-2c generates the theme from src/styles/tokens.css. */
private val skeletonPageColour = Color(0xFFFFFFFF)

/**
 * The whole app. It measures its window and hands the matching layout to [AppFrame].
 * Safe areas (camera, home bar, the Duo's side camera) are respected by each frame, never
 * switched off, so nothing important is drawn under them (Robert, 16 Dec 2026).
 */
@Composable
fun App() {
    BoxWithConstraints(modifier = Modifier.fillMaxSize().background(skeletonPageColour)) {
        // Step 1: the window's width in points decides the layout, never the device name.
        val layout = layoutForWidth(maxWidth.value.toInt())

        // Step 2: draw the frame for that layout.
        AppFrame(layout = layout)
    }
}

/**
 * The frame for one layout. Phase 1 (phones) draws the same empty page for both; the
 * tablet sidebar arrives in phase 2 as its own branch here.
 *
 * @param layout which layout the window gets, from [layoutForWidth].
 */
@Composable
internal fun AppFrame(layout: AppLayout) {
    when (layout) {
        AppLayout.Phone -> Unit
        AppLayout.Tablet -> Unit
    }
}
