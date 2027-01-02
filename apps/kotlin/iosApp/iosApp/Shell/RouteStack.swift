// One navigation stack's list of pushed screens, kept as route keys (APPS-IOS-4, APPS Apple).
// Who calls it: ShellStacks (which owns one per tab), NavigationHost, and the Kotlin navigator through
// the closures NavigationHost passes.
// What it calls next: PhoneShellBridgeKt.isKnownRouteKey, to drop keys an older version saved, and
// PagesOwnerBridgeKt.pagesStamp, to drop the pages of a member who has left (S1-E16-92).
import Observation
import SharedUi

/// The screens pushed on top of one tab's root, bottom first, as AppRoute keys ("story/<id>").
///
/// It is a class (not a plain array in @State) because the Kotlin screens hold on to the open and
/// back closures for their whole life: the closures must always reach the current list, not a copy.
@Observable
final class RouteStack {
    /// The keys of the pushed screens, bottom first. Empty means the tab's root is showing.
    var routeKeys: [String] = []

    /// True once the saved stack was brought back, so switching tabs never restores it again over
    /// what the member did since (onAppear runs every time a tab is shown).
    private var hasRestored = false

    /// Pushes a screen. Called by a shared screen through LocalAppNavigator.open(route).
    func open(routeKey: String) {
        routeKeys.append(routeKey)
    }

    /// Goes back one screen; does nothing on the root, where there is nothing to go back to.
    func back() {
        if !routeKeys.isEmpty {
            routeKeys.removeLast()
        }
    }

    /// Goes back to the tab's first screen. Called when the member taps the tab they are already
    /// on, which on iPhone always returns to its top level (Apple HIG, Tab bars).
    func popToRoot() {
        if !routeKeys.isEmpty {
            routeKeys.removeAll()
        }
    }

    /// The list as one string for SceneStorage, which can't keep an array. Keys never hold a
    /// line break (AppRoute builds them from IDs, handles and fixed words), so it separates them.
    /// The first line is the stamp that says whose pages they are.
    var savedForm: String {
        ([PagesOwnerBridgeKt.pagesStamp()] + routeKeys).joined(separator: "\n")
    }

    /// Restores a list saved by ``savedForm`` once per launch, leaving out keys today's app no
    /// longer knows. A list of a member who has left is not brought back. Later calls do nothing.
    func restoreOnce(from saved: String) {
        guard !hasRestored else { return }
        hasRestored = true
        let lines = saved.split(separator: "\n").map(String.init)
        guard lines.first == PagesOwnerBridgeKt.pagesStamp() else { return }
        routeKeys = lines.dropFirst().filter { PhoneShellBridgeKt.isKnownRouteKey(routeKey: $0) }
    }
}

/// Every tab's RouteStack, owned by RootTabView so the tab bar can send a tab back to its first
/// screen when the member taps the tab they are already on (APPS-IOS-6).
@Observable
final class ShellStacks {
    /// Not observed: a stack is created while SwiftUI draws the tab bar, and observing that would
    /// make the bar redraw itself in a loop. Each RouteStack is observed on its own.
    @ObservationIgnored private var stacks: [String: RouteStack] = [:]

    /// The stack of one tab (or Search), made the first time it is asked for.
    func stack(for selection: String) -> RouteStack {
        if let existing = stacks[selection] {
            return existing
        }
        let created = RouteStack()
        stacks[selection] = created
        return created
    }

    /// Closes every screen of every tab: the member they belong to has left (S1-E16-92).
    func closeAll() {
        stacks.values.forEach { $0.popToRoot() }
    }
}
