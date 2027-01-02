// The iPhone and iPad app's frame: Apple's own tab bar and menu (APPS-IOS-1, APPS Apple).
// iPhone: Home, Library, Write and Profile as icons, with Search apart (S1-E16-60). iPad: the same
// places with their names in Apple's menu at the left, with Inbox and Together, the shelves opened
// last and a foot (S1-E16-53, 57). The member can close the menu; iOS remembers that, and then
// the places stand at the top (S1-E16-18g; Robert, 23 Dec 2026).
// Who calls it: ContentView.swift.
// What it calls next: PhoneShellBridgeKt and MenuBridgeKt in the SharedUi framework for the places, what
// the menu knows and the Compose screens; NavigationHost for each place's stack of screens;
// PlaceLabels.swift and PadMenuParts.swift for what the menu shows; AppleSearchField.swift for an
// iPhone's search.
//
// Sources: Robert, 1 Dec 2026 (ADR 0017): Apple's own tab bar and navigation (Liquid Glass) on
// iPhone. Robert, 1 Jan 2027: icons only on phones, Search stays apart, and the
// menu of design picture 107.
import SwiftUI
import UIKit
import SharedUi

/// The tab bar and the screen of the selected place.
struct RootTabView: View {
    /// The selected place. SceneStorage keeps it when iOS closes the app in the background, so the app
    /// reopens where the member left (Apple HIG, Tab bars: restore state).
    @SceneStorage("rootTab.selectedRoute")
    private var selectedRoute: String = PhoneShellBridgeKt.startTabRoute()

    /// Whether the member keeps the menu and its shelves open; iOS fills it in and we keep it.
    @AppStorage("rootTab.menu") private var menuCustomization: TabViewCustomization

    /// Each place's stack of screens, kept here so a second tap on a tab can empty it.
    @State private var stacks = ShellStacks()

    /// What the menu knows; nil until the saved login is read.
    @State private var menu: MenuShown?

    /// True while the words stand under an iPhone's tabs.
    @State private var hasWords = false

    /// Where the member was when they opened Settings from the menu; nil at any other time.
    @State private var placeBeforeSettings: String?

    /// Changes each time a member leaves; the first screens are then made anew (S1-E16-92).
    @State private var pagesStamp = PagesOwnerBridgeKt.pagesStamp()

    /// How high the foot of the menu is; the foot tells it.
    @State private var footHeight: CGFloat = 132

    /// The least room kept for the foot. Apple measures it only once, when the menu opens, so a foot that
    /// grew later ran off the screen (iOS 27.3). The foot stands at the bottom of this room.
    private static let footRoom: CGFloat = 210

    /// True while the places stand in the menu, false while they stand at the top.
    @State private var isMenuOpen = true

    /// Light or dark; the foot is made again when it changes.
    @Environment(\.colorScheme) private var colorScheme

    /// Very large text leaves no room for the shelves over the foot (design rule 11).
    @Environment(\.dynamicTypeSize) private var textSize

    /// A small window has Apple's tab bar at its foot, where shelves have no place.
    @Environment(\.horizontalSizeClass) private var windowWidth

    /// True on an iPad, also in a small window: only the iPad has a menu.
    private let isPad = UIDevice.current.userInterfaceIdiom == .pad

    private let home = TopLevelDestination.home.route
    private let library = TopLevelDestination.library.route
    private let profile = TopLevelDestination.profile.route

    var body: some View {
        appleFrame
            // Step 1: follow who is logged in, the Inbox's number and the shelves.
            .task {
                MenuBridgeKt.watchMenu { menu = $0 }
                PhoneShellBridgeKt.watchTabWords { hasWords = $0.boolValue }
                PagesOwnerBridgeKt.watchPagesOwner { closePages(stamp: $0) }
                // A pressed notification opens its page on top of the open place (S1-E16-42c).
                PhoneNotificationsBridgeKt.watchPressedNotifications { stacks.stack(for: openPlace).open(routeKey: $0) }
            }
            // Step 2: the menu marks the open place and reads its numbers again.
            .onChange(of: openPlace, initial: true) { tellMenu() }
            // Step 3: Back from Settings leads to where the member was.
            .onChange(of: stacks.stack(for: profile).routeKeys) { leaveSettingsWhenClosed() }
    }

    /// Apple's frame for this device.
    @ViewBuilder private var appleFrame: some View {
        if isPad {
            TabView(selection: selection) { padPlaces }
                .tabViewStyle(.sidebarAdaptable)
                .defaultAdaptableTabBarPlacement(.sidebar)
                .tabViewCustomization($menuCustomization)
                .tabViewSidebarHeader { PadMenuHead() }
                .tabViewSidebarBottomBar { foot }
        } else {
            TabView(selection: selection) { phonePlaces }
                // On iOS 27 Apple sets Search apart only when its tab also starts the search (tried on iOS
                // 27.3: without this line it stands in the bar with the others).
                .tabViewSearchActivation(.searchTabSelection)
        }
    }
}

// MARK: - The places

private extension RootTabView {
    /// The four tabs of an iPhone, as icons, and Search as Apple's own button apart.
    @TabContentBuilder<String> var phonePlaces: some TabContent<String> {
        ForEach(PhoneShellBridgeKt.phoneTabs(), id: \.route) { destination in
            Tab(value: destination.route) {
                tabScreen(destination)
            } label: {
                PhoneTabLabel(place: place(of: destination), hasWord: hasWords)
            }
            .accessibilityLabel(Text(LocalizedStringKey(place(of: destination).titleKey)))
        }
        // Apple's search role sets it apart from the four tabs as a button of its own (Robert, 1 Jan 2027).
        // The empty word is as in the other tabs; without it Apple writes "Search".
        Tab(value: Place.search.route, role: .search) { phoneSearchScreen } label: { PhoneTabLabel(place: .search, hasWord: hasWords) }
            .accessibilityLabel(Text(LocalizedStringKey(Place.search.titleKey)))
    }

    /// The places of an iPad's menu. Home, Search, Library, Write, Inbox and Together stand
    /// in one list; Profile is at the foot, and only among the tabs when the menu is closed.
    @TabContentBuilder<String> var padPlaces: some TabContent<String> {
        padTab(.home)
        // Without Apple's search role, so the icon stands in line with the others.
        Tab(value: Place.search.route) { searchScreen } label: { PadPlaceLabel(place: .search, isOpen: openPlace == Place.search.route) }
        padTab(.library)
        padTab(.write)
        padTab(.profile)
            .customizationID("ghemotoc.profile")
            .customizationBehavior(.disabled, for: .sidebar, .tabBar)
            // Apple hides a tab in both places at once, so it is hidden only while the menu is open.
            .defaultVisibility(isMenuOpen ? .hidden : .visible, for: .sidebar)
        if !isVisitor {
            // No TabSection: without a name Apple still draws an empty heading with an arrow.
            ForEach(PhoneShellBridgeKt.menuOnlyPages(), id: \.route) { page in
                Tab(value: page.route) {
                    menuPageScreen(page)
                } label: {
                    PadPlaceLabel(place: Place(menuPage: page), isOpen: openPlace == page.route)
                }
                .badge(page == .inbox ? menu?.inboxBadge.map { Text(verbatim: $0) } : nil)
                .customizationID("ghemotoc.\(page.route)")
                .customizationBehavior(.disabled, for: .sidebar, .tabBar)
                // Only in the menu. Hiding it from the tab bar with defaultVisibility brings Apple's Edit button.
                .tabPlacement(.sidebarOnly)
                .defaultVisibility(visibilityInMenu(of: page.route), for: .sidebar)
            }
        }
        if !shelves.isEmpty {
            TabSection(LocalizedStringKey("library:tabs.shelves")) {
                ForEach(shelves, id: \.id) { shelf in
                    Tab(value: shelf.placeRoute) {
                        shelfScreen(shelf)
                    } label: {
                        // Apple cuts a long name with "…"; VoiceOver reads the whole of it.
                        Text(verbatim: shelf.name)
                    }
                    // As words, because Apple hides the number 0. At the top the number would be a red
                    // badge, which says "something new", so it stands in the menu only.
                    .badge(isMenuOpen ? Text(verbatim: shelf.storyCount.formatted()) : nil)
                    .customizationID("ghemotoc.\(shelf.placeRoute)")
                    .customizationBehavior(.disabled, for: .sidebar, .tabBar)
                    .tabPlacement(.sidebarOnly)
                    .defaultVisibility(visibilityInMenu(of: shelf.placeRoute), for: .sidebar)
                }
            }
            .customizationID("ghemotoc.shelves")
            .customizationBehavior(.disabled, for: .sidebar, .tabBar)
            .tabPlacement(.sidebarOnly)
        }
    }

    /// Apple keeps the last opened place of the menu in the bar at the top, also after another place
    /// opens (iOS 27.3). So with the menu closed only the open one stays visible.
    func visibilityInMenu(of route: String) -> Visibility {
        isMenuOpen || openPlace == route ? .visible : .hidden
    }

    /// One of the four tabs in the iPad's menu.
    func padTab(_ destination: TopLevelDestination) -> some TabContent<String> {
        Tab(value: destination.route) {
            tabScreen(destination)
        } label: {
            PadPlaceLabel(place: place(of: destination), isOpen: openPlace == destination.route)
        }
    }

    /// The name and icon of a tab; a visitor's fourth tab says "Log in" (S1-E16-54).
    func place(of destination: TopLevelDestination) -> Place {
        destination == .profile && isVisitor ? .logIn : Place(tab: destination)
    }

    /// True once it is sure that nobody is logged in.
    var isVisitor: Bool { menu?.isVisitor == true }

    /// The shelves the menu has room for.
    var shelves: [MenuShelf] {
        guard isPad, windowWidth != .compact, !textSize.isAccessibilitySize else { return [] }
        return menu?.shelves ?? []
    }
}

// MARK: - The screens

private extension RootTabView {
    func tabScreen(_ destination: TopLevelDestination) -> some View {
        host(destination.route, titleKey: place(of: destination).titleKey) { open, back, bar, onBar in
            PhoneShellBridgeKt.TabRootViewController(destination: destination, openRouteKey: open, goBack: back, appleBar: bar, onBar: onBar)
        }
    }

    /// Search on an iPad: the page draws its own field.
    var searchScreen: some View { searchPage(with: nil) { _ in } }

    /// Search on an iPhone, with Apple's own field at the foot (S1-E16-65).
    var phoneSearchScreen: some View {
        WithAppleSearchField { search, onSearch in searchPage(with: search, onSearch: onSearch) }
            // Apple's field holds the last search too.
            .id(pagesStamp)
    }

    func searchPage(with search: AppleSearch?, onSearch: @escaping (AppleSearchShown) -> Void) -> some View {
        host(Place.search.route, titleKey: Place.search.titleKey) { open, back, bar, onBar in
            PhoneShellBridgeKt.SearchRootViewController(
                openRouteKey: open, goBack: back, appleBar: bar, onBar: onBar, appleSearch: search, onSearch: onSearch
            )
        }
    }

    func menuPageScreen(_ page: MenuPage) -> some View {
        host(page.route, titleKey: Place(menuPage: page).titleKey) { open, back, bar, onBar in
            PhoneShellBridgeKt.MenuPageViewController(page: page, openRouteKey: open, goBack: back, appleBar: bar, onBar: onBar)
        }
    }

    func shelfScreen(_ shelf: MenuShelf) -> some View {
        host(shelf.placeRoute, titleKey: "library:tabs.shelves") { open, back, bar, onBar in
            MenuBridgeKt.MenuShelfViewController(shelfId: shelf.id, openRouteKey: open, goBack: back, appleBar: bar, onBar: onBar)
        }
    }

    /// A place's own stack of screens, which also tells the shared screens where the tabs stand.
    func host(
        _ route: String,
        titleKey: String,
        makeRoot: @escaping RootMaker
    ) -> some View {
        NavigationHost(storageKey: route, titleKey: titleKey, stack: stacks.stack(for: route), makeRoot: makeRoot)
            // A new stamp makes the first screen anew, without what was typed or found on it.
            .id(pagesStamp)
            .tellingWhereTabsStand { isMenuOpen = $0 }
    }

    /// The foot of the menu: the story to continue, the account, Settings and Log out.
    var foot: some View {
        ComposeScreen {
            MenuBridgeKt.MenuFootViewController(
                openRouteKey: { stacks.stack(for: openPlace).open(routeKey: $0) },
                openProfile: { selection.wrappedValue = profile },
                openSettings: openSettings,
                onHeight: { footHeight = CGFloat($0.doubleValue) }
            )
        }
        // Apple doesn't tell the menu's foot that light turned to dark, so it is made again then.
        .id(colorScheme)
        .frame(height: footHeight)
        // The foot never touches the menu's edge (design rule 9).
        .padding(PadMenuHead.inside)
        .frame(height: max(Self.footRoom, footHeight + 2 * PadMenuHead.inside), alignment: .bottom)
    }
}

// MARK: - Moving between the places

private extension RootTabView {
    /// The tab bar's selection. A tap on the place already shown sends it back to its first screen, as
    /// in Apple's own apps (Apple HIG, Tab bars); a tap on another place just switches.
    var selection: Binding<String> {
        Binding(
            get: { openPlace },
            set: { tapped in
                leaveSettingsFor(tapped)
                if tapped == openPlace { stacks.stack(for: tapped).popToRoot() }
                selectedRoute = tapped
            }
        )
    }

    /// The place on screen. A place that is gone, such as a deleted shelf, the Inbox after logging out or
    /// a tab an older version saved, gives way to the nearest one, so Apple never gets a place it hasn't.
    var openPlace: String {
        if selectedRoute == Place.search.route || PhoneShellBridgeKt.isKnownTabRoute(route: selectedRoute) {
            return selectedRoute
        }
        if selectedRoute.hasPrefix(MenuShelf.routeStart) {
            return shelves.contains { $0.placeRoute == selectedRoute } ? selectedRoute : library
        }
        let isMenuPage = PhoneShellBridgeKt.menuOnlyPages().contains { $0.route == selectedRoute }
        return isPad && isMenuPage && !isVisitor ? selectedRoute : home
    }

    /// A member has left: every page closes, so the next person finds none of them (S1-E16-92).
    func closePages(stamp: String) {
        // First, so that the empty Settings list doesn't send the person back to another place.
        placeBeforeSettings = nil
        stacks.closeAll()
        pagesStamp = stamp
    }

    /// Opens Settings from the menu. Settings belongs to Profile, so it opens there, and Back leads to
    /// where the member was (design rule 4).
    func openSettings() {
        let settings = MenuBridgeKt.settingsRouteKey()
        let stack = stacks.stack(for: profile)
        // Settings is open already: back to its first page.
        placeBeforeSettings = placeBeforeSettings ?? openPlace
        // Profile may not have been open yet. Without this its first showing brings back the saved list
        // over Settings, and the first press on Settings does nothing.
        stack.restoreOnce(from: "")
        stack.routeKeys = [settings]
        selectedRoute = profile
        tellMenu()
    }

    /// Back was pressed on Settings: the member returns to the place before it.
    func leaveSettingsWhenClosed() {
        guard let before = placeBeforeSettings,
              !stacks.stack(for: profile).routeKeys.contains(MenuBridgeKt.settingsRouteKey()) else { return }
        placeBeforeSettings = nil
        selectedRoute = before
        tellMenu()
    }

    /// Another place was picked while Settings from the menu was open: Profile starts at its first
    /// screen again.
    func leaveSettingsFor(_ tapped: String) {
        guard placeBeforeSettings != nil else { return }
        placeBeforeSettings = nil
        stacks.stack(for: profile).popToRoot()
        if tapped == profile { tellMenu() }
    }

    /// Tells the shared code which place is open. Settings isn't a place of the menu, so then no row is
    /// marked.
    func tellMenu() {
        PhoneShellBridgeKt.hideTabWords()
        MenuBridgeKt.menuPlaceOpened(isProfile: openPlace == profile && placeBeforeSettings == nil)
    }
}

/// Tells the shared Kotlin screens where Apple's tabs stand, so Home leaves out what the iPad's menu
/// already shows. iOS says it only to the views inside a tab, so each tab carries this.
private struct TabsPlaceReporter: ViewModifier {
    /// Hears true when the menu opens and false when it closes.
    let menuOpened: (Bool) -> Void
    @Environment(\.tabBarPlacement) private var placement

    func body(content: Content) -> some View {
        content
            .onAppear(perform: report)
            .onChange(of: placement) { report() }
    }

    /// Passes the place on; a tab that isn't in sight has none and says nothing.
    private func report() {
        guard let placement else { return }
        menuOpened(placement == .sidebar)
        PhoneShellBridgeKt.tabsMoved(isInMenu: placement == .sidebar, isAtTop: placement == .topBar)
    }
}

private extension View {
    /// See ``TabsPlaceReporter``.
    func tellingWhereTabsStand(menuOpened: @escaping (Bool) -> Void) -> some View {
        modifier(TabsPlaceReporter(menuOpened: menuOpened))
    }
}
