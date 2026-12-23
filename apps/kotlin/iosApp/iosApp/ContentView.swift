// The app's root view (APPS-1; tab bar since APPS-IOS-1, APPS Apple).
// Who calls it: iOSApp.swift.
// What it calls next: RootTabView, Apple's tab bar hosting the shared Kotlin screens.
import SwiftUI

/// The app's root view. Safe areas (camera, home bar, the Duo's side camera) stay on:
/// the shared screens keep important content clear of them (Robert, 16 Dec 2026).
struct ContentView: View {
    /// The look picked in Settings › Appearance: "day", "night", or nothing for the iPhone's own.
    /// AppChoices.ios.kt writes it; SwiftUI redraws the moment it changes (S1-E16-22).
    @AppStorage("app-look") private var pickedLook: String?

    var body: some View {
        RootTabView()
            .preferredColorScheme(colorScheme)
    }

    /// The picked look for the whole app, Apple's own bars included; nil follows the iPhone.
    private var colorScheme: ColorScheme? {
        switch pickedLook {
        case "day": return .light
        case "night": return .dark
        default: return nil
        }
    }
}
