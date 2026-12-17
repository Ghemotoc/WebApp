// Shows one shared Compose screen inside SwiftUI (APPS-3a, APPS Apple).
// Who calls it: the tab roots in RootTabView and, later, every screen pushed onto a tab's
// NavigationStack.
// What it calls next: the factory it is given, which returns a Kotlin view controller from the
// SharedUi framework (for example TabRootViewControllerKt.TabRootViewController).
//
// Why a factory and not a fixed screen: SwiftUI rebuilds views often, but each Compose screen must
// be created once and then kept, or it would lose its scroll position and state. SwiftUI calls
// makeUIViewController only once for each place in the view tree, so the factory runs once there.
import SwiftUI
import UIKit

/// Wraps a Kotlin view controller so SwiftUI can place it like any other view.
struct ComposeScreen: UIViewControllerRepresentable {
    /// Makes the Kotlin view controller. Called once for each place this view appears.
    let makeScreen: () -> UIViewController

    /// Step 1 of SwiftUI's lifecycle: build the Kotlin screen the first time it is needed.
    func makeUIViewController(context: Context) -> UIViewController {
        let screen = makeScreen()
        // A clear background lets the tab bar's glass show what scrolls under it, as Apple's own
        // apps do; the Compose screen paints its own page colour.
        screen.view.backgroundColor = .clear
        return screen
    }

    /// SwiftUI calls this when its own state changes. The Compose screen keeps its own state, so
    /// there is nothing to hand over here.
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}
