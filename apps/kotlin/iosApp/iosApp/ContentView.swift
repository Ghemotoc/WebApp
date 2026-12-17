// Hosts the shared Compose screens inside SwiftUI (APPS-1).
// Who calls it: iOSApp.swift.
// What it calls next: MainViewController() in :shared:ui (Kotlin), through the SharedUi framework.
import SwiftUI
import UIKit
import SharedUi

/// Wraps the Kotlin view controller so SwiftUI can show it.
struct ComposeView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        MainViewControllerKt.MainViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

/// The app's root view. Safe areas (camera, home bar, the Duo's side camera) stay on:
/// the shared screens keep important content clear of them (Robert, 16 Dec 2026).
struct ContentView: View {
    var body: some View {
        ComposeView()
    }
}
