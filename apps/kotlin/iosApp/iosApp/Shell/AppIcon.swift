// The pictures that SwiftUI draws: Apple's own symbols on iPhone and iPad (Robert, 1 Jan 2027).
// Who calls it: PlaceLabels.swift for the tabs and the menu, PageBarContent.swift for a page's buttons.
// What it calls next: AppleSymbolsKt in the SharedUi framework for the symbol's name.
import SwiftUI
import UIKit
import SharedUi

/// Finds the picture for one of our icon names.
enum AppIcon {
    /// Apple's symbol; our own drawing (npm run apps:theme) where Apple has none for it.
    static func image(_ name: String) -> Image {
        if let symbol = AppleSymbolsKt.appleSymbol(icon: name) { return Image(systemName: symbol) }
        return Image("ghemotoc.\(name)")
    }

    /// True when there is a picture, so that no button is ever empty.
    static func exists(_ name: String) -> Bool {
        AppleSymbolsKt.appleSymbol(icon: name) != nil || UIImage(named: "ghemotoc.\(name)") != nil
    }
}
