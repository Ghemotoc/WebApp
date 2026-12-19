// The iPhone app's frame: Apple's own tab bar with Home, Library, Write and Profile, and Search
// apart at the trailing end of the bar (APPS-IOS-1, APPS Apple).
// Who calls it: ContentView.swift.
// What it calls next: PhoneShellBridgeKt in the SharedUi framework, for the list of tabs and the
// Compose screen of each tab and of Search; NavigationHost for each one's stack of screens; TabLabel
// for each tab's name and icon.
//
// Sources: Robert, 1 Dec 2026 (ADR 0017): Apple's own tab bar and navigation (Liquid Glass) on
// iPhone. Robert, 4 Dec 2026, native design canvas: four tabs Home, Library, Write, Profile, with
// Search apart. iOS 26 draws a Tab with the .search role as its own round glass button at the end
// of the bar, which is that design.
import SwiftUI
import SharedUi

/// The tab bar and the screen of the selected tab.
struct RootTabView: View {
    /// The value of the Search tab. It is only an inner name for the selection, never shown, and
    /// it can't clash with a tab's route because no tab is called "search" (TopLevelDestination).
    static let searchSelection = "search"

    /// Search's name in the generated Localizable.xcstrings (APPS-2b), for VoiceOver and the back
    /// button of screens opened from Search.
    static let searchTitleKey = "common:nav.search"

    /// The tabs, in order, from the shared Kotlin list, so iPhone and Android always agree.
    private let tabs: [TopLevelDestination] = PhoneShellBridgeKt.phoneTabs()

    /// The selected tab's route. SceneStorage keeps it when iOS closes the app in the background,
    /// so the app reopens on the tab the member left (Apple HIG, Tab bars: restore state).
    @SceneStorage("rootTab.selectedRoute")
    private var selectedRoute: String = PhoneShellBridgeKt.startTabRoute()

    /// Each tab's stack of screens, kept here so a second tap on a tab can empty it.
    @State private var stacks = ShellStacks()

    /// The tab bar's selection. A tap on the tab already shown sends it back to its first screen,
    /// as in Apple's own apps (Apple HIG, Tab bars); a tap on another tab just switches.
    private var tabSelection: Binding<String> {
        Binding(
            get: { selectedRoute },
            set: { tappedSelection in
                if tappedSelection == selectedRoute {
                    stacks.stack(for: tappedSelection).popToRoot()
                }
                selectedRoute = tappedSelection
            }
        )
    }

    var body: some View {
        TabView(selection: tabSelection) {
            // Step 1: the four tabs, each with its own navigation stack (NavigationHost).
            ForEach(tabs, id: \.route) { destination in
                Tab(value: destination.route) {
                    NavigationHost(
                        storageKey: destination.route,
                        titleKey: destination.labelKey,
                        stack: stacks.stack(for: destination.route)
                    ) { open, back in
                        PhoneShellBridgeKt.TabRootViewController(
                            destination: destination,
                            openRouteKey: open,
                            goBack: back
                        )
                    }
                } label: {
                    TabLabel(destination: destination)
                }
            }

            // Step 2: Search, drawn by iOS as the separate round button at the end of the bar.
            // iOS gives it its own name ("Search", in the phone's language) and magnifying glass.
            Tab(value: Self.searchSelection, role: .search) {
                NavigationHost(
                    storageKey: Self.searchSelection,
                    titleKey: Self.searchTitleKey,
                    stack: stacks.stack(for: Self.searchSelection)
                ) { open, back in
                    PhoneShellBridgeKt.SearchRootViewController(openRouteKey: open, goBack: back)
                }
            }
        }
        // Step 3: a route saved by an older version may name a tab that no longer exists; fall
        // back to the start tab instead of showing nothing.
        .onAppear(perform: dropUnknownSavedTab)
    }

    /// Replaces a saved selection that is neither a known tab nor Search with the start tab.
    private func dropUnknownSavedTab() {
        let isSearch = selectedRoute == Self.searchSelection
        if !isSearch && !PhoneShellBridgeKt.isKnownTabRoute(route: selectedRoute) {
            selectedRoute = PhoneShellBridgeKt.startTabRoute()
        }
    }
}

/// One tab's name and line icon in the bar.
///
/// The name is looked up in Localizable.xcstrings, which APPS-2b generates from src/locales under
/// the same key as the website ("common:nav.home"), so no word is typed here (CLAUDE.md rule 4).
/// The icon is the generated vector image "ghemotoc.<iconName>" from APPS-2c, drawn from the
/// website's own line SVGs (CLAUDE.md rule 16). Both are template images, so the bar tints them.
struct TabLabel: View {
    let destination: TopLevelDestination

    var body: some View {
        Label {
            Text(LocalizedStringKey(destination.labelKey))
        } icon: {
            Image("ghemotoc.\(destination.iconName)")
        }
    }
}
