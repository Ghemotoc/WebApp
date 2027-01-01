// What a page puts into Apple's navigation bar: its title in the middle and its buttons at the end, on
// the line of the Back button (S1-E16-56).
// Who calls it: RootScreen and PushedScreen in NavigationHost.swift.
// What it calls next: PhoneShellBridgeKt for the title's fonts; the page itself when a button is pressed.
import SwiftUI
import UIKit
import SharedUi

/// The title and the buttons of one page.
struct PageBarContent: ToolbarContent {
    /// What the page shows now; nil until it is drawn.
    let shown: AppleBarShown?

    /// Tells the page that the button at this place was pressed.
    let press: (Int32) -> Void

    var body: some ToolbarContent {
        if let title = shown?.title {
            ToolbarItem(placement: .principal) { PageBarTitle(title: title) }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            ForEach(shown?.buttons ?? [], id: \.place) { button in
                PageBarButton(button: button, press: press)
            }
        }
    }
}

/// The title, with a small line under it where the page has one. A long one ends in "…"; VoiceOver
/// still reads the whole of it.
private struct PageBarTitle: View {
    let title: AppleBarTitle

    var body: some View {
        VStack(spacing: 0) {
            Text(words)
                .font(AppFonts.title(isInButtonLetters: title.isInButtonLetters))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            if let subtitle = title.subtitle {
                Text(verbatim: subtitle)
                    .font(AppFonts.subtitle)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    /// The title in its own language, so VoiceOver reads a French story's name in French.
    private var words: AttributedString {
        var text = AttributedString(title.text)
        text.languageIdentifier = title.language
        return text
    }
}

/// One button: a line icon, words, or the raspberry main button.
private struct PageBarButton: View {
    let button: AppleBarButton
    let press: (Int32) -> Void

    var body: some View {
        if button.isMain {
            plainButton.buttonStyle(.glassProminent)
        } else {
            plainButton
        }
    }

    private var plainButton: some View {
        Button {
            press(button.place)
        } label: {
            // Apple's symbol, or our own drawing where Apple has none. An icon without either says its name instead, so no button is ever empty.
            if let icon = button.icon, AppIcon.exists(icon) {
                AppIcon.image(icon)
            } else {
                Text(verbatim: button.words).font(AppFonts.button)
            }
        }
        // The Inbox's number; VoiceOver hears it in the name.
        .badge(button.badge.map { Text(verbatim: $0) })
        .accessibilityLabel(Text(verbatim: button.spokenName))
        .disabled(button.isResting)
    }
}
