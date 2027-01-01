// Apple's own search field at the foot of an iPhone, for our Search page (S1-E16-65).
// Who calls it: RootTabView.swift, for the Search tab of an iPhone. An iPad keeps the field of the page.
// What it calls next: AppleSearch in the SharedUi framework, which hands the words to the page.
//
// Apple opens the field with the keyboard when Search is pressed, and goes back to the tab the reader
// came from when the field is closed: RootTabView sets .tabViewSearchActivation(.searchTabSelection).
// The field stands on this one tab and not on the TabView, because there every tab would get it
// (Apple's answer in its developer forum, thread 804537).
import SwiftUI
import SharedUi

/// The Search page with Apple's field.
struct WithAppleSearchField<Page: View>: View {
    /// Makes the page. It gets what it shares with the field, and tells each change through the second.
    @ViewBuilder let page: (AppleSearch, @escaping (AppleSearchShown) -> Void) -> Page

    /// What the page and the field share; made once.
    @State private var search = AppleSearch()

    /// What the page wants the field to show; nil until the page is drawn.
    @State private var shown: AppleSearchShown?

    /// The words in the field.
    @State private var typed = ""

    /// True while the keyboard is up.
    @FocusState private var isTyping: Bool

    var body: some View {
        page(search, { shown = $0 })
            .searchable(text: words, prompt: Text(verbatim: shown?.example ?? ""))
            .searchFocused($isTyping)
            // Kotlin draws the page, so Apple doesn't see its lists scroll: a drag closes the keyboard here.
            .gesture(DragOverPage { isTyping = false })
            // Results come only now, never while typing (Robert, 25 December 2026).
            .onSubmit(of: .search) { search.search() }
            // A search started, also by a tap on a recent one: its words stand in the field, and the
            // keyboard makes room for the results.
            .onChange(of: shown?.started?.number) {
                typed = shown?.started?.text ?? typed
                isTyping = false
            }
    }

    /// The field's words. The page hears each change and says how much of it the field keeps.
    private var words: Binding<String> {
        Binding(get: { typed }, set: { typed = search.type(text: $0) })
    }
}

/// Notices a drag over the page and leaves the drag itself to the page, so its lists still scroll.
private struct DragOverPage: UIGestureRecognizerRepresentable {
    /// Called once, when a drag starts.
    let started: () -> Void

    /// Apple's own drag recognizer, which never takes the touch away from the page.
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.cancelsTouchesInView = false
        pan.delegate = context.coordinator
        return pan
    }

    /// Closes the keyboard at the start of a drag.
    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        guard recognizer.state == .began else { return }
        started()
        // The field that Apple opens with the tab doesn't always tell its focus, so it is asked directly too.
        recognizer.view?.window?.endEditing(false)
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Together { Together() }

    /// Lets the page's own gestures go on at the same time.
    final class Together: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool { true }
    }
}
