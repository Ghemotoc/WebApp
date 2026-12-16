/*
 * The bridge from the iPhone frame to the shared screens (APPS-1).
 * Who calls it: ContentView.swift in iosApp, through the SharedUi framework.
 * What it calls next: App() in commonMain.
 * Apple's own tab bar and navigation stay in SwiftUI (ADR 0017); this hosts what is inside.
 */
package tech.ghemotoc.ui

import androidx.compose.ui.window.ComposeUIViewController
import platform.UIKit.UIViewController

/** A UIKit view controller showing the shared Compose screens, for SwiftUI to host. */
fun MainViewController(): UIViewController = ComposeUIViewController { App() }
