// Finds and presses things by the words a person sees (S1-E16-85).
// Who calls it: VisitorLook.swift.
// What it calls next: Apple's XCUITest, which reads the same names that VoiceOver says. Our shared
// pages are drawn by Compose, which gives Apple those names.
import XCTest

@MainActor
extension XCUIApplication {
    /// How long a page may take to come from the server.
    private static let patience: TimeInterval = 15

    /// The first thing whose name is `words`, or starts with them.
    private func named(_ words: String) -> XCUIElement {
        let all = descendants(matching: .any)
        let exact = all.matching(NSPredicate(format: "label == %@", words)).firstMatch
        return exact.exists ? exact : all.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }

    /// Waits for `words` and scrolls down to them when they aren't on the screen yet: a long list only
    /// makes the rows that are near.
    ///
    /// - Parameter scrolls: how many times to scroll at most.
    /// - Returns: the thing with these words; ask `exists` whether it came.
    func shown(_ words: String, scrolls: Int = 8) -> XCUIElement {
        // Step 1: wait for the page.
        let end = Date().addingTimeInterval(Self.patience)
        while !named(words).exists, Date() < end { usleep(300_000) }
        // Step 2: look further down.
        for _ in 0..<scrolls where !isOnScreen(named(words)) { swipeUp() }
        return named(words)
    }

    /// Presses the thing with these words: a tab of the bar, or else something on the page. The test fails
    /// when it isn't there.
    func press(_ words: String, file: StaticString = #filePath, line: UInt = #line) {
        let tab = tabBars.buttons[words].firstMatch
        if tab.exists { return tab.tap() }
        let thing = shown(words)
        XCTAssertTrue(thing.exists, "Nothing is called “\(words)”", file: file, line: line)
        thing.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Apple's field on an iPhone, and the field of our own page on an iPad.
    var searchField: XCUIElement {
        let apple = searchFields.firstMatch
        if apple.waitForExistence(timeout: 5) { return apple }
        // Compose calls its fields text views.
        return textViews.firstMatch.exists ? textViews.firstMatch : textFields.firstMatch
    }

    /// The paragraphs on the page now, the one nearest to the middle first.
    func paragraphsOnPage() throws -> [String] {
        // Compose tells about the page before the swipes until it is asked once, so the first answer is thrown away.
        _ = try snapshot()
        sleep(2)
        let page = windows.firstMatch.frame
        return Self.everything(in: try snapshot())
            .filter { $0.label.count >= Self.sentence && !$0.frame.isEmpty && page.intersects($0.frame) }
            .sorted { abs($0.frame.midY - page.midY) < abs($1.frame.midY - page.midY) }
            .map(\.label)
    }

    /// A text of this many letters is a paragraph and not a button or a title.
    private static let sentence = 40

    /// A part of the page with every part inside it.
    private static func everything(in part: XCUIElementSnapshot) -> [XCUIElementSnapshot] {
        [part] + part.children.flatMap { everything(in: $0) }
    }

    /// Writes what stands on the page into the log, for a step that failed.
    func describePage() {
        let named = debugDescription.split(separator: "\n").filter { $0.contains("label:") || $0.contains("value:") }
        print("On the page:\n" + named.prefix(80).map { String($0.prefix(160)) }.joined(separator: "\n"))
    }

    /// True when the middle of a thing stands inside the window and not behind the tabs, where a press
    /// would open a tab instead.
    private func isOnScreen(_ thing: XCUIElement) -> Bool {
        guard thing.exists else { return false }
        let frame = thing.frame
        let tabs = tabBars.firstMatch
        // The Continue bar stands right above the tabs and is about as high.
        let foot = tabs.exists ? tabs.frame.minY - tabs.frame.height : CGFloat.infinity
        let middle = CGPoint(x: frame.midX, y: frame.midY)
        return !frame.isEmpty && windows.firstMatch.frame.contains(middle) && middle.y < foot
    }
}
