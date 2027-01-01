// The navigation stack of one tab or of Search: a shared Compose root screen, with the screens it
// opens pushed on top by Apple's own NavigationStack (APPS-IOS-1; pushed screens since APPS-IOS-4).
// Who calls it: RootTabView, once for each tab and once for Search, with that tab's RouteStack.
// What it calls next: ComposeScreen with PhoneShellBridgeKt.RouteViewController for pushed screens,
// and the root view controller it is given.
//
// Each tab keeps its own stack, so moving to another tab and back keeps where the member was, and the
// back swipe from the left edge is Apple's own (Apple HIG, Tab bars). The stack is saved with
// SceneStorage, so the app reopens on the same screen after iOS closed it in the background.
import SwiftUI
import SharedUi
import UIKit

/// Makes the Kotlin view controller of a place's first page.
/// - open and back: this stack's two actions.
/// - bar: what the page puts into Apple's bar while the tabs stand at the top of an iPad.
/// - onBar: hears the page's buttons now and each time they change.
typealias RootMaker = (
    _ open: @escaping (String) -> Void,
    _ back: @escaping () -> Void,
    _ bar: AppleBar,
    _ onBar: @escaping (AppleBarShown) -> Void
) -> UIViewController

/// One tab's (or Search's) navigation stack.
struct NavigationHost: View {
    /// Where SceneStorage keeps this stack; one per tab, so stacks don't mix.
    let storageKey: String

    /// The root screen's name: read by VoiceOver and shown on the back button of pushed screens.
    /// A key from the generated Localizable.xcstrings (APPS-2b), never a typed word.
    let titleKey: String

    /// This tab's list of pushed screens, owned by RootTabView (ShellStacks).
    let stack: RouteStack

    /// Makes the root's Kotlin view controller.
    let makeRoot: RootMaker

    @SceneStorage private var savedStack: String

    init(
        storageKey: String,
        titleKey: String,
        stack: RouteStack,
        makeRoot: @escaping RootMaker
    ) {
        self.storageKey = storageKey
        self.titleKey = titleKey
        self.stack = stack
        self.makeRoot = makeRoot
        self._savedStack = SceneStorage(wrappedValue: "", "navigation.\(storageKey)")
    }

    var body: some View {
        // Step 1: the stack's path is the list of route keys; pushing a key shows its screen.
        NavigationStack(path: Bindable(stack).routeKeys) {
            RootScreen(titleKey: titleKey, stack: stack, makeRoot: makeRoot)
                .navigationDestination(for: String.self) { routeKey in
                    PushedScreen(routeKey: routeKey, stack: stack)
                }
        }
        // Step 2: bring back the stack iOS saved, then keep saving it as it changes.
        .onAppear { stack.restoreOnce(from: savedStack) }
        .onChange(of: stack.routeKeys) { savedStack = stack.savedForm }
    }

}

/// The first page of a place. It draws its own heading, so the navigation bar stays hidden here. Only
/// with an iPad's tabs at the top its buttons stand in Apple's bar, on the line of those tabs, and the
/// open tab is the heading (S1-E16-68).
private struct RootScreen: View {
    let titleKey: String
    let stack: RouteStack
    let makeRoot: RootMaker

    /// What the page puts into the bar. Kotlin fills it in; a press goes back through it.
    @State private var appleBar = AppleBar()

    /// The buttons as the page has them now.
    @State private var shownBar: AppleBarShown?

    /// Where Apple's tabs stand.
    @Environment(\.tabBarPlacement) private var placement

    var body: some View {
        ComposeScreen {
            makeRoot({ stack.open(routeKey: $0) }, { stack.back() }, appleBar, { shownBar = $0 })
        }
        .sharedScreenLayout()
        // Only the Back button of the next screen and VoiceOver use the name; drawn, it would get a row
        // of its own under the tabs that already say it.
        .navigationTitle(Text(LocalizedStringKey(titleKey)))
        .toolbar(removing: .title)
        .toolbar { PageBarContent(shown: shownBar, press: { appleBar.press(place: $0) }) }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        .toolbar(bar, for: .navigationBar)
        .toolbar(tabs, for: .tabBar)
    }

    /// Apple's bar on a first page. Under a page that was opened from Search on an iPhone it stays, unseen:
    /// with Apple's search field a hidden bar stops the swipe back halfway (tried on iOS 27.3).
    private var bar: Visibility {
        if placement == .topBar { return .visible }
        let isPhoneSearch = titleKey == Place.search.titleKey && UIDevice.current.userInterfaceIdiom == .phone
        return isPhoneSearch && !stack.routeKeys.isEmpty ? .visible : .hidden
    }

    /// A first page always has the tabs or the iPad's menu, also when the member comes from the reader in
    /// another tab, which hides them. With a page on top of it an iPhone leaves the choice to that page.
    /// An iPad asks again here, because its tabs at the top follow the first page: they go for the reader.
    private var tabs: Visibility {
        guard let top = stack.routeKeys.last else { return .visible }
        guard UIDevice.current.userInterfaceIdiom == .pad else { return .automatic }
        return PhoneShellBridgeKt.hidesTabs(routeKey: top, isPad: true) ? .hidden : .visible
    }
}

/// A screen pushed onto a stack: Apple's own navigation bar, above the shared Compose screen for the
/// route. The bar holds the Back button, the page's title and the page's buttons (S1-E16-56).
private struct PushedScreen: View {
    let routeKey: String
    let stack: RouteStack

    /// True while the screen itself asks for the whole phone, such as a new series (S1-E16-28).
    @State private var asksForWholeScreen = false

    /// The reader's own paper while a text is open; nil for every other screen, where the bar is clear.
    @State private var paper: BarPaper?

    /// What the page puts into the bar. Kotlin fills it in; a press goes back through it.
    @State private var appleBar = AppleBar()

    /// The title and the buttons as the page has them now.
    @State private var shownBar: AppleBarShown?

    var body: some View {
        ComposeScreen {
            PhoneShellBridgeKt.RouteViewController(
                routeKey: routeKey,
                openRouteKey: { stack.open(routeKey: $0) },
                goBack: { stack.back() },
                onWholeScreen: { asksForWholeScreen = $0.boolValue },
                onClockStrip: { paper = $0 },
                appleBar: appleBar,
                onBar: { shownBar = $0 }
            )
        }
        .sharedScreenLayout()
        // The page's name also goes to the Back button of the next screen and to VoiceOver.
        .navigationTitle(Text(verbatim: shownBar?.title?.text ?? ""))
        .toolbar { PageBarContent(shown: shownBar, press: { appleBar.press(place: $0) }) }
        .toolbar(.visible, for: .navigationBar)
        // The bar is Apple's own, without a painted color, so the page shows through (S1-E16-51). Only a
        // text to read has its own paper there, and the clock turns dark or light with it (board B05).
        .toolbarBackground(barColor, for: .navigationBar)
        .toolbarColorScheme(paper.map { $0.isDark ? .dark : .light }, for: .navigationBar)
        .toolbarBackgroundVisibility(paper == nil ? .automatic : .visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        // The reader takes the whole phone, so its own line of progress sits at the foot (board B02).
        .toolbar(isFullScreen || (asksForWholeScreen && !isPad) ? .hidden : .automatic, for: .tabBar)
    }

    /// What Apple paints behind the clock and the Back button.
    private var barColor: Color {
        guard let paper else { return .clear }
        return Color(red: paper.red, green: paper.green, blue: paper.blue)
    }

    /// True for a screen that has no tab bar under it; Kotlin decides, so both phones agree.
    private var isFullScreen: Bool {
        PhoneShellBridgeKt.hidesTabs(routeKey: routeKey, isPad: isPad)
    }

    /// True on an iPad, where the menu beside the page stays while a form is open.
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
}

private extension View {
    /// What every hosted Compose screen needs around it in SwiftUI.
    func sharedScreenLayout() -> some View {
        self
            // The Compose screen reads the safe areas (status bar, bars, home bar, the Duo's side
            // camera) itself and keeps content clear of them (Robert, 16 Dec 2026), while its page
            // colour runs under the glass bars as in Apple's own apps.
            .ignoresSafeArea()
            // The page colour (white by day, black at night, APPS-2c) shows behind the Compose
            // screen while it starts, so there is no flash of another colour.
            .background(Color("ghemotoc.page").ignoresSafeArea())
    }
}
