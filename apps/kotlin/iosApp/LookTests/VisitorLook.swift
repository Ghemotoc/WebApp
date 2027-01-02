// Opens the app as a visitor, presses through its pages and takes a picture of each, by day and by
// night (S1-E16-85).
// Who calls it: .github/workflows/iphone-look.yml, through the scheme "Look", on a small iPhone, a
// large iPhone and an iPad. It is not part of the app and never reaches a store.
// What it calls next: the app itself, by the words that stand on its buttons, and Presses.swift.
//
// It never logs in and never sends a form, a report or a comment. What the app reads comes from
// scripts/iphone-look/server.ts: classics from the live site, and invented people everywhere else.
import XCTest

@MainActor
final class VisitorLook: XCTestCase {
    private let app = XCUIApplication()

    /// The book the pictures show: long chapters, and free everywhere.
    private let classic = "A Christmas Carol"

    /// A poem in Arabic, which reads from right to left.
    private let arabicClassic = "سلام الباي"

    override func setUp() async throws {
        // Later steps need the earlier ones, so a test stops at its first problem.
        continueAfterFailure = false
        // Every test starts on Home, in English, whatever the one before left open.
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-ApplePersistenceIgnoreState", "YES"]
        XCUIDevice.shared.appearance = .light
        // On its side an iPad has its menu beside the page. Upright the menu lies over it and takes the presses.
        if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
        app.launch()
    }

    override func tearDown() async throws {
        if testRun?.hasSucceeded == false { app.describePage() }
        XCUIDevice.shared.appearance = .light
    }

    /// Home, from the saved answers. Together isn't here: only members have a way to it.
    func testHome() {
        XCTAssertTrue(app.shown("The Salt Mine Choir").exists, "Home shows its stories")
        takePictures("home")
    }

    /// The Classics page from Search, a search, the story page and the reader.
    func testClassics() {
        app.press("Search")
        app.press("Classics")
        XCTAssertTrue(app.shown("Recently added", scrolls: 12).exists, "Classics shows its lists")
        takePictures("classics")
    }

    /// One search for a classic, and what it opens.
    func testSearchStoryAndReader() {
        search(for: classic)
        XCTAssertTrue(app.shown("Filter").exists, "The search found something")
        takePictures("search")
        app.press(classic)
        XCTAssertTrue(app.shown("Start reading").exists, "The story page opened")
        takePictures("story")
        app.press("Start reading")
        sleep(3)
        takePictures("reader")
    }

    /// A poem in Arabic stands at the right, and so do its words in the reader.
    func testArabic() {
        search(for: arabicClassic)
        app.press(arabicClassic)
        XCTAssertTrue(app.shown("Start reading").exists, "The story page opened")
        takePictures("arabic-story")
        app.press("Start reading")
        sleep(3)
        takePictures("arabic-reader")
    }

    /// What a writer shares of a story's world: invented, from the saved answers.
    func testStoryWorld() {
        app.press("The Salt Mine Choir")
        app.press("Story world")
        XCTAssertTrue(app.shown("Mira Dalca").exists, "The world shows its people")
        takePictures("story-world")
    }

    /// The Log in page and Settings. Nothing is typed there.
    func testLogInAndSettings() {
        app.press("Log in")
        sleep(1)
        takePictures("log-in")
        app.press("Settings")
        sleep(1)
        takePictures("settings")
    }

    /// Every letter typed in the search field arrives, in the right order (S1-E16-77).
    func testEveryTypedLetterArrives() {
        app.press("Search")
        let sentence = "the keeper of the lighthouse counted the waves until morning and wrote each number down "
        let typed = String(String(repeating: sentence, count: 3).prefix(199)) + "x"
        let field = app.searchField
        field.tap()
        field.typeText(typed)
        sleep(1)
        XCTAssertEqual(field.value as? String, typed, "The field holds the 200 typed letters")
    }

    /// A long chapter scrolls, and its words stay on the page. The app keeps a reader's place only for a
    /// member, so Continue isn't tried here.
    func testALongChapterScrolls() throws {
        search(for: classic)
        app.press(classic)
        // The first chapter is only a few lines long, so the second one is read.
        app.press("2. Stave I:")
        sleep(3)
        let atTheTop = try XCTUnwrap(app.paragraphsOnPage().first, "The chapter opens with its words")
        for _ in 0..<5 { app.swipeUp() }
        let furtherOn = try app.paragraphsOnPage()
        XCTAssertFalse(furtherOn.isEmpty, "The reader shows a line")
        XCTAssertFalse(furtherOn.contains(atTheTop), "The page moved on")
        takePictures("reader-further-on")
    }

    /// Types words in the search field and presses Search on the keyboard.
    private func search(for words: String) {
        app.press("Search")
        let field = app.searchField
        field.tap()
        field.typeText(words + "\n")
        sleep(3)
    }

    /// Takes the page by day and by night. The names tell name-pictures.ts which files are ours.
    private func takePictures(_ name: String) {
        for (look, word) in [(XCUIDevice.Appearance.light, "day"), (.dark, "night")] {
            XCUIDevice.shared.appearance = look
            // The colors change with a short fade.
            sleep(1)
            let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            picture.name = "\(name)_\(word)"
            picture.lifetime = .keepAlways
            add(picture)
        }
        XCUIDevice.shared.appearance = .light
    }
}
