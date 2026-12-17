// The root of one tab and of Search: a navigation stack holding a shared Compose screen
// (APPS-IOS-1, APPS Apple).
// Who calls it: RootTabView.
// What it calls next: ComposeScreen with PhoneShellBridgeKt.TabRootViewController or
// SearchRootViewController from the SharedUi framework.
//
// Each tab gets its own NavigationStack, so moving to another tab and back keeps where the member
// was, and the back swipe from the left edge is Apple's own (Apple HIG, Tab bars). Screens pushed
// onto these stacks arrive with the area builders' stories.
import SwiftUI
import SharedUi

/// One tab's navigation stack with its shared root screen.
struct TabRootView: View {
    let destination: TopLevelDestination

    var body: some View {
        NavigationStack {
            ComposeScreen {
                PhoneShellBridgeKt.TabRootViewController(destination: destination)
            }
            // The Compose screen reads the safe areas (status bar, tab bar, home bar, the Duo's
            // side camera) itself and keeps content clear of them (Robert, 16 Dec 2026), while
            // its page colour runs under the glass bars as in Apple's own apps.
            .ignoresSafeArea()
            // The page colour (white by day, black at night, generated from tokens.css by APPS-2c)
            // shows behind the Compose screen while it starts, so there is no flash of another colour.
            .background(Color("ghemotoc.page").ignoresSafeArea())
            // The tab's name is the screen title VoiceOver reads; the screen draws its own heading,
            // so the bar hides until a screen is pushed.
            .navigationTitle(Text(LocalizedStringKey(destination.labelKey)))
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

/// Search's navigation stack with the shared Search screen.
struct SearchRootView: View {
    var body: some View {
        NavigationStack {
            ComposeScreen {
                PhoneShellBridgeKt.SearchRootViewController()
            }
            .ignoresSafeArea()
            .background(Color("ghemotoc.page").ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
