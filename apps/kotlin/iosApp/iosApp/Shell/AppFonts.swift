// The website's own letters for the parts that SwiftUI draws: Apple's bar over a page and the top of the
// iPad's menu (S1-E16-56, S1-E16-53).
// Who calls it: PageBarContent.swift and PadMenuParts.swift.
// What it calls next: PhoneShellBridgeKt.barFontAddresses() for the font files inside the app.
import CoreText
import SwiftUI
import SharedUi

/// The app's own letters in Apple's bar. They grow with the member's text size, as far as Apple lets
/// a bar grow; above that a long press shows the words large.
enum AppFonts {
    /// Makes the fonts known to iOS the first time one is used. If a font can't be read, iOS draws its
    /// own letters instead, so the title is never missing.
    private static let areKnown: Bool = PhoneShellBridgeKt.barFontAddresses()
        .compactMap { URL(string: $0) }
        .map { CTFontManagerRegisterFontsForURL($0 as CFURL, .process, nil) }
        .allSatisfy { $0 }

    /// The size of a bar's title on every board: 17, which is also Apple's own.
    private static let titleSize: CGFloat = 17

    /// A page's name in the headings' letters; a chapter's name in the buttons' letters (board B05).
    static func title(isInButtonLetters: Bool) -> Font {
        named(isInButtonLetters ? "Inter-SemiBold" : "Literata-SemiBold", size: titleSize, like: .headline)
    }

    /// The small line under a title.
    static var subtitle: Font { named("Inter-Regular", size: 13, like: .footnote) }

    /// A button in words.
    static var button: Font { named("Inter-SemiBold", size: 15, like: .subheadline) }

    /// The name beside the emblem at the top of the iPad's menu: 20, as on the board.
    static var wordmark: Font { named("FunnelDisplay-Bold", size: 20, like: .title3) }

    private static func named(_ name: String, size: CGFloat, like style: Font.TextStyle) -> Font {
        _ = areKnown
        return .custom(name, size: size, relativeTo: style)
    }
}
