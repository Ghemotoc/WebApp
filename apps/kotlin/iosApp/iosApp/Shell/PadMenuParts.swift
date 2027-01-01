// What the iPad's menu has beside its places: the head, and the route of a shelf (S1-E16-53, 57).
// Who calls it: RootTabView.
// What it calls next: MenuBridgeKt for the name, and AppFonts for its letters.
import SwiftUI
import SharedUi

/// The cat and the name at the top of the menu. Apple draws the button that closes the menu beside it.
struct PadMenuHead: View {
    /// The room around what stands at the head and the foot of the menu, as on every board.
    static let inside: CGFloat = 12

    /// The height of the cat; it grows with the member's text size, as the name does.
    @ScaledMetric(relativeTo: .title3) private var emblemHeight: CGFloat = 27

    var body: some View {
        HStack(spacing: 8) {
            Image("ghemotoc.emblem")
                .resizable()
                .scaledToFit()
                .frame(height: emblemHeight)
                .accessibilityHidden(true)
            Text(verbatim: MenuBridgeKt.wordmark())
                .font(AppFonts.wordmark)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color("ghemotoc.heading"))
        .padding(.horizontal, Self.inside)
        // Without it the name stands right on top of the first place.
        .padding(.bottom, Self.inside)
    }
}

extension MenuShelf {
    /// How the route of every shelf in the menu starts.
    static let routeStart = "shelf/"

    /// The shelf's place in the menu.
    var placeRoute: String { Self.routeStart + id }
}
