// One navigation stack's list of pushed screens, kept as route keys (APPS-IOS-4, APPS Apple).
// Who calls it: NavigationHost, and the Kotlin navigator through the closures NavigationHost passes.
// What it calls next: PhoneShellBridgeKt.isKnownRouteKey, to drop keys an older version saved.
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

    /// The list as one string for SceneStorage, which can't keep an array. Keys never hold a
    /// line break (AppRoute builds them from IDs, handles and fixed words), so it separates them.
    var savedForm: String {
        routeKeys.joined(separator: "\n")
    }

    /// Restores a list saved by ``savedForm``, leaving out keys today's app no longer knows.
    func restore(from saved: String) {
        let savedKeys = saved.split(separator: "\n").map(String.init)
        routeKeys = savedKeys.filter { PhoneShellBridgeKt.isKnownRouteKey(routeKey: $0) }
    }
}
