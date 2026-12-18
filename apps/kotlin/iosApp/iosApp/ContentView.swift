// The app's root view (APPS-1; tab bar since APPS-IOS-1, APPS Apple).
// Who calls it: iOSApp.swift.
// What it calls next: RootTabView, Apple's tab bar hosting the shared Kotlin screens.
import SwiftUI

/// The app's root view. Safe areas (camera, home bar, the Duo's side camera) stay on:
/// the shared screens keep important content clear of them (Robert, 16 Dec 2026).
struct ContentView: View {
    var body: some View {
        RootTabView()
    }
}
