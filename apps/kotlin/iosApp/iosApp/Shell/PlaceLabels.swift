// The name and the line icon of each place in the iPhone's tab bar and the iPad's menu.
// Who calls it: RootTabView.
// What it calls next: the generated Localizable.xcstrings for the names (npm run apps:texts) and
// AppIcon for the pictures: Apple's own symbols.
import SwiftUI
import SharedUi

/// One place: its route, the key of its name and its icon.
struct Place {
    let route: String
    let titleKey: String
    let icon: String

    /// Search. No tab is called "search" (TopLevelDestination), so the route can't clash.
    static let search = Place(route: "search", titleKey: "common:nav.search", icon: "search")

    /// A visitor's fourth tab: the same place as Profile, with the way in (S1-E16-54).
    static let logIn = Place(
        route: TopLevelDestination.profile.route,
        titleKey: "common:nav.logIn",
        icon: TopLevelDestination.profile.iconName
    )
}

extension Place {
    /// One of the four tabs, as the shared Kotlin list describes it.
    init(tab: TopLevelDestination) {
        self.init(route: tab.route, titleKey: tab.labelKey, icon: tab.iconName)
    }

    /// A page that only the iPad's menu has: two speech bubbles for Inbox, people for Together.
    init(menuPage: MenuPage) {
        self.init(
            route: menuPage.route,
            titleKey: "common:nav.\(menuPage.route)",
            icon: menuPage == .inbox ? "messages" : "people"
        )
    }
}

/// A tab on an iPhone: the icon alone (Robert, 1 Jan 2027). The word is there but empty: in a trial on iOS
/// 27.3 that was the only way in which a word can come and go later, and the icon stays centred. The name
/// that VoiceOver says stands on the tab itself (RootTabView), because Apple doesn't read it from here.
struct PhoneTabLabel: View {
    let place: Place

    var body: some View {
        Label {
            Text(verbatim: "")
        } icon: {
            AppIcon.image(place.icon)
        }
    }
}

/// A place on an iPad: the icon and the name. The open place has the filled form of the icon, where Apple
/// has one.
struct PadPlaceLabel: View {
    let place: Place
    let isOpen: Bool

    var body: some View {
        Label {
            Text(LocalizedStringKey(place.titleKey))
        } icon: {
            AppIcon.image(place.icon).symbolVariant(isOpen ? .fill : .none)
        }
    }
}
