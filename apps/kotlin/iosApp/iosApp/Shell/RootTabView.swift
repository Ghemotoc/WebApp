// The iPhone and iPad app's frame: Apple's own tab bar with Home, Library, Write and Profile, and
// Search apart at the trailing end of the bar (APPS-IOS-1, APPS Apple). On an iPad the tabs stand in
// Apple's menu at the left, with Inbox and Together, until the member closes it; iOS remembers that,
// and then the tabs stand at the top (S1-E16-18g; Robert, 23 Dec 2026).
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
import UIKit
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

    /// Which tabs the member's menu shows and whether it is open; iOS fills it in and we keep it.
    @AppStorage("rootTab.menu") private var menuCustomization: TabViewCustomization

    /// The height of the box with the story to continue; it grows with the member's text size.
    @ScaledMetric private var continueBoxHeight: CGFloat = 84

    /// The room around what stands at the foot of the menu: 12, as on every board.
    private static let menuInside: CGFloat = 12

    /// True on an iPad, also in a small window: only the iPad has a menu.
    private let isPad = UIDevice.current.userInterfaceIdiom == .pad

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
                    .tellingWhereTabsStand()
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
                .tellingWhereTabsStand()
            }

            // Step 3: the iPad's menu also has Inbox and Together. At the top or at the foot there is
            // no room for them, so there Home leads to them, as on iPhone.
            if isPad {
                ForEach(PhoneShellBridgeKt.menuOnlyPages(), id: \.route) { page in
                    Tab(value: page.route) {
                        NavigationHost(
                            storageKey: page.route,
                            titleKey: MenuPageLabel.titleKey(of: page),
                            stack: stacks.stack(for: page.route)
                        ) { open, back in
                            PhoneShellBridgeKt.MenuPageViewController(page: page, openRouteKey: open, goBack: back)
                        }
                        .tellingWhereTabsStand()
                    } label: {
                        MenuPageLabel(page: page)
                    }
                    .customizationID("ghemotoc.\(page.route)")
                    .defaultVisibility(.hidden, for: .tabBar)
                }
            }
        }
        // Step 4: Apple's menu at the left of an iPad, open until the member closes it. On iPhone
        // these change nothing.
        .tabViewStyle(.sidebarAdaptable)
        .defaultAdaptableTabBarPlacement(.sidebar)
        .tabViewCustomization($menuCustomization)
        .tabViewSidebarBottomBar { continueBox }
        // Step 5: a route saved by an older version may name a tab that no longer exists; fall
        // back to the start tab instead of showing nothing.
        .onAppear(perform: dropUnknownSavedTab)
    }

    /// The story to go on with, at the foot of the menu. It opens on the tab in sight.
    private var continueBox: some View {
        ComposeScreen {
            PhoneShellBridgeKt.ContinueBoxViewController(openRouteKey: { routeKey in
                stacks.stack(for: selectedRoute).open(routeKey: routeKey)
            })
        }
        .frame(height: continueBoxHeight)
        // The box never touches the menu's edge (S1-E16-56).
        .padding([.horizontal, .bottom], Self.menuInside)
    }

    /// Replaces a saved selection that is neither a known tab, Search nor a page of the iPad's menu
    /// with the start tab.
    private func dropUnknownSavedTab() {
        let isSearch = selectedRoute == Self.searchSelection
        let isMenuPage = isPad && PhoneShellBridgeKt.menuOnlyPages().contains { $0.route == selectedRoute }
        if !isSearch && !isMenuPage && !PhoneShellBridgeKt.isKnownTabRoute(route: selectedRoute) {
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

/// The name and line icon of a page that only the iPad's menu has.
struct MenuPageLabel: View {
    let page: MenuPage

    /// The page's name in the generated Localizable.xcstrings (APPS-2b).
    static func titleKey(of page: MenuPage) -> String {
        "common:nav.\(page.route)"
    }

    var body: some View {
        Label {
            Text(LocalizedStringKey(Self.titleKey(of: page)))
        } icon: {
            // The website's line icons: two speech bubbles, and people (NavIcon.tsx).
            Image(page.route == "inbox" ? "ghemotoc.messages" : "ghemotoc.people")
        }
    }
}

/// Tells the shared Kotlin screens where Apple's tabs stand, so Home leaves out what the iPad's menu
/// already shows. iOS says it only to the views inside a tab, so each tab carries this.
private struct TabsPlaceReporter: ViewModifier {
    @Environment(\.tabBarPlacement) private var placement

    func body(content: Content) -> some View {
        content
            .onAppear(perform: report)
            .onChange(of: placement) { report() }
    }

    /// Passes the place on; a tab that isn't in sight has none and says nothing.
    private func report() {
        guard let placement else { return }
        PhoneShellBridgeKt.tabsMoved(isInMenu: placement == .sidebar, isAtTop: placement == .topBar)
    }
}

private extension View {
    /// See ``TabsPlaceReporter``.
    func tellingWhereTabsStand() -> some View {
        modifier(TabsPlaceReporter())
    }
}
