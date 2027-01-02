/*
 * Opens every screen of the app and saves a picture of it (APPS-SHOTS-1), so a person can look at
 * the app without a phone. A screen that crashes, or asks the database something no answer was
 * recorded for, fails the test.
 * Where the pictures go: androidApp/build/screen-pictures/. How to record: src/test/pictures/README.md.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.Test
import kotlin.test.assertEquals
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.stories.StoryListKind

private const val READER = "teacher"
private const val SHELF = "00000000-0000-4000-9200-000000000001"
private val FICTION = AppRoute.StoryList(StoryListKind.Category, "fiction")
private val MYSTERY = AppRoute.StoryList(StoryListKind.Tag, "mystery")
private val COOKERY = AppRoute.StoryList(StoryListKind.Genre, "cookery")
private const val LARGEST_TEXT = 2f

/** The button that goes to a saved place. */
private const val GO_THERE = "Go back there"
/** A member without a story, and one whose parent hasn't agreed yet. */
private const val NEW_WRITER = "blocker"
private const val WAITING_MEMBER = "kid_14_waiting"

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], application = android.app.Application::class, shadows = [DrawnPdf::class])
class ScreenPicturesTest {
    /**
     * One test for every picture on purpose: Compose keeps its frame clock for the whole run and
     * Robolectric replaces the clock between tests, so a second test would only ever draw Home.
     */
    @Test
    fun `every screen opens for a visitor and a member, on each size, at night and in other languages`() {
        photograph(person = null, visitorShots() + partsShots())
        photograph(person = null, noticeShots(), liveNotice("important", REPAIRS_NOTICE))
        photograph("newcomer", newcomerShots())
        stepsBeforeWriting().forEach { (answers, shots) -> photograph("newcomer", shots, answers) }
        photograph("story-pages", storyPageShots())
        photograph("reader-pages", termsOverComment(), mapOf(TERMS_QUESTION to NEW_TERMS, "${SampleDatabase.REFUSES}post_comment" to "true"))
        photograph("reader-pages", readerShots() + cookingShots() + scriptShots())
        photograph(READER, memberShots() + poemNoteShots() + mainScreensInOtherLooks() + mainScreensInNewLanguages() + windowShots() + guideShots() + promptShots() + tabletShots() + bookShots())
        photograph("inbox", inboxShots() + inLongLanguages(inboxShots()))
        photograph("forums", forumShots() + inLongLanguages(forumShots()))
        photograph("forums", listOf(Shot("together-nothing-new", route = AppRoute.Together)), mapOf(FOLLOWED_QUESTION to NOTHING_NEW))
        photograph("classes", classShots() + inLongLanguages(classShots()))
        photograph("settings-pages", settingsShots())
        photograph("atlas-pages", atlasShots())
        photograph(NEW_WRITER, listOf(Shot("write-empty", TopLevelDestination.Write)))
        photograph(WAITING_MEMBER, listOf(Shot("write-off", TopLevelDestination.Write)))
        walkThroughTheEditor()
        walkThroughTheEditorsParts()
        walkThroughRecipesAndHowTos()
        walkBetweenStories()
        walkBetweenChats()
        walkThroughOwnStories()
        walkWithTheContinueBar()
        walkThroughTheTabs()
        walkThroughTheEmptyPages()
        walkThroughTheFreeRoom()
        walkThroughTheTabletMenu()
        walkWithTheKeyboard()
        walkPastALogOut()
        openTheSampleOfAnExercise()
        walkThroughLanguages()
        walkThroughThePlan()
        walkThroughSheets()
        walkThroughASeries()
        compareOnOtherScreens()
        walkWithTheTimer()
        walkThroughNamesAndPrompts()
        timerOnOtherScreens()
        walkWithTheNotifications()
        walkThroughPublishing()
        publishOnOtherScreens()
        walkThroughSearch()
        walkThroughADownload()
        walkThroughTheDownloadWindow()
        walkThroughOwnFiles()
        walkThroughStoryStats()
        walkThroughReaderComments()
        walkThroughWritingDays()
        walkThroughReadingDays()
        walkThroughWhatReadersSee()
        walkThroughChangingThePlan()
        walkThroughShapingThePlan()
        walkThroughAQuoteCard()
        walkOnAHalfOpenPhone()
        reportEverything()
        assertEquals(emptySet(), SpokenNames.missing, "Controls that a screen reader can't name")
        assertEquals(emptySet(), SpokenNames.tooSmall, "Controls smaller than WCAG 2.2 allows")
        assertEquals(emptySet(), LinesOfFacts.found, "Facts that wrapped and kept their dots (S1-E16-49)")
    }

    /** What a person without an account can open. */
    private fun visitorShots(): List<Shot> = listOf(
        Shot("visitor-home"),
        Shot("visitor-home-tablet", device = Device.Tablet),
        Shot("visitor-log-in-tablet", route = AppRoute.LogIn, device = Device.Tablet),
        Shot("visitor-home-large", textSize = LARGEST_TEXT),
        Shot("visitor-home-ro", language = "ro"),
        Shot("visitor-home-sv", language = "sv"),
        Shot("visitor-join-nb-large", route = AppRoute.Join, language = "nb", textSize = LARGEST_TEXT),
        Shot("visitor-home-night", device = Device.PhoneNight),
        Shot("visitor-browse-foot", route = AppRoute.Browse, isAtFoot = true),
        Shot("visitor-library", TopLevelDestination.Library),
        Shot("visitor-write", TopLevelDestination.Write),
        Shot("visitor-guide-end", route = AppRoute.Guide("how-to-start-a-story"), isAtFoot = true),
        Shot("visitor-profile", TopLevelDestination.Profile),
        Shot("visitor-log-in", route = AppRoute.LogIn),
        Shot("visitor-log-in-night", route = AppRoute.LogIn, device = Device.PhoneNight),
        Shot("visitor-log-in-ro-large", route = AppRoute.LogIn, language = "ro", textSize = LARGEST_TEXT),
        Shot("visitor-log-in-code", route = AppRoute.LogIn, taps = listOf("Email me a code")),
        Shot("visitor-log-in-reset", route = AppRoute.LogIn, taps = listOf("Forgot the password?")),
        join,
        join.copy(name = "visitor-join-night", device = Device.PhoneNight),
        join.copy(name = "visitor-join-ro-large", language = "ro", textSize = LARGEST_TEXT),
        joinForm,
        joinForm.copy(name = "visitor-join-form-small", device = Device.SmallPhone),
        joinForm.copy(name = "visitor-join-form-tablet", device = Device.Tablet),
        joinForm.copy(name = "visitor-join-form-large", textSize = LARGEST_TEXT),
        joinForm.copy(name = "visitor-join-form-problems", taps = joinForm.taps + "Join free"),
        Shot("visitor-story", route = AppRoute.Story("sample-1")),
        Shot("visitor-reader", route = AppRoute.Chapter("sample-1", "smp00101")),
    )

    /** Home on the day of joining: the tips and the two shelves (answers/newcomer.json, written by hand). */
    private fun newcomerShots(): List<Shot> = listOf(
        Shot("home-new-member"),
        Shot("home-new-member-large", textSize = LARGEST_TEXT),
    )

    /** The other forms of a story's page and its windows (answers/story-pages.json, written by hand). */
    private fun storyPageShots(): List<Shot> {
        val cookbook = Shot("cookbook", route = AppRoute.Story("cookbook"))
        val long = Shot("story-long", route = AppRoute.Story("long"))
        val gate = Shot("gate-mature", route = AppRoute.Story("mature"))
        val classic = Shot("classic-missing", route = AppRoute.Story("poezii"))
        val series = Shot("reader-series", route = AppRoute.Series("under-slanic"))
        return listOf(
            Shot("home-because-you-read", isAtFoot = true),
            Shot("home-because-you-read-de-large", language = "de", textSize = LARGEST_TEXT, isAtFoot = true),
            series,
            series.copy(name = "reader-series-night", device = Device.PhoneNight),
            series.copy(name = "reader-series-ro-small", language = "ro", device = Device.SmallPhone),
            series.copy(name = "reader-series-de-large", language = "de", textSize = LARGEST_TEXT),
            series.copy(name = "reader-series-menu", taps = listOf("More options")),
            series.copy(name = "reader-series-not-here", route = AppRoute.Series("not-here")),
            long.copy(name = "story-long-foot", isAtFoot = true),
            long.copy(name = "story-long-foot-night", isAtFoot = true, device = Device.PhoneNight),
            long.copy(name = "story-long-foot-large", isAtFoot = true, textSize = LARGEST_TEXT),
            long.copy(name = "story-long-foot-tablet", isAtFoot = true, device = Device.Tablet),
            classic,
            Shot("classic-author", route = AppRoute.Author("ana-vesper")),
            Shot("classic-author-foot", route = AppRoute.Author("ana-vesper"), isAtFoot = true),
            Shot("classic-author-ro-large", route = AppRoute.Author("ana-vesper"), language = "ro", textSize = LARGEST_TEXT),
            Shot("classic-author-tablet", route = AppRoute.Author("ana-vesper"), device = Device.Tablet),
            Shot("classic-author-night", route = AppRoute.Author("ana-vesper"), device = Device.PhoneNight),
            classic.copy(name = "classic-missing-open", taps = listOf("5 to 10")),
            classic.copy(name = "classic-missing-night", device = Device.PhoneNight),
            classic.copy(name = "classic-missing-de-large", language = "de", textSize = LARGEST_TEXT, isAtFoot = true),
            classic.copy(name = "classic-missing-contents", route = AppRoute.StoryContents("poezii")),
            long,
            long.copy(name = "story-long-ro-large", language = "ro", textSize = LARGEST_TEXT),
            long.copy(name = "story-unfolded", taps = listOf("Chapters 3 to 12")),
            long.copy(name = "story-menu", taps = listOf("More options")),
            long.copy(name = "window-details", taps = listOf(DETAILS_OF_LONG)),
            long.copy(name = "window-details-large", taps = listOf(DETAILS_OF_LONG), textSize = LARGEST_TEXT),
            Shot("story-contents-long", route = AppRoute.StoryContents("long")),
            Shot("story-two-languages", route = AppRoute.Story("two-languages")),
            Shot("story-poems", route = AppRoute.Story("poems")),
            cookbook,
            cookbook.copy(name = "cookbook-night", device = Device.PhoneNight),
            cookbook.copy(name = "cookbook-ro-large", language = "ro", textSize = LARGEST_TEXT),
            cookbook.copy(name = "cookbook-filtered", taps = listOf("Vegetarian", "Under\u00a030\u00a0min")),
            Shot("cookbook-contents", route = AppRoute.StoryContents("cookbook")),
            Shot("story-not-here", route = AppRoute.Story("not-here")),
            gate,
            gate.copy(name = "gate-mature-night", device = Device.PhoneNight),
            gate.copy(name = "gate-mature-by-law", route = AppRoute.Story("mature-by-law")),
            gate.copy(name = "gate-historical", route = AppRoute.Story("historical")),
            gate.copy(name = "gate-historical-large", route = AppRoute.Story("historical"), textSize = LARGEST_TEXT),
        )
    }

    /** The other forms of a chapter and its windows (answers/reader-pages.json, written by hand). */
    private fun readerShots(): List<Shot> {
        fun chapterOf(story: String) = AppRoute.Chapter(story, "rdr1")
        val ends = Shot("reader-end", route = chapterOf("ends"))
        val translated = Shot("reader-translated", route = chapterOf("translated"))
        val historical = Shot("reader-historical", route = chapterOf("historical"))
        return listOf(
            ends,
            ends.copy(name = "reader-end-ro-large", language = "ro", textSize = LARGEST_TEXT),
            ends.copy(name = "reader-end-night", device = Device.PhoneNight),
            Shot("reader-story-end", route = chapterOf("last")),
            Shot("reader-next-book", route = chapterOf("choir-one")),
            Shot("reader-next-book-night", route = chapterOf("choir-one"), device = Device.PhoneNight),
            Shot("reader-next-book-large", route = chapterOf("choir-one"), isAtFoot = true, language = "fr", textSize = LARGEST_TEXT, device = Device.SmallPhone),
            Shot("reader-latest", route = chapterOf("latest")),
            translated,
            translated.copy(name = "window-read-in", taps = listOf("More options", "Read in")),
            Shot("reader-classic", route = chapterOf("classic")),
            Shot("reader-missing-language", route = chapterOf("missing")),
            historical,
            historical.copy(name = "reader-historical-large", textSize = LARGEST_TEXT),
            Shot("reader-hebrew", route = chapterOf("hebrew")),
            Shot("comments-hebrew", route = AppRoute.ChapterComments("hebrew", "rdr1")),
        ) + commentShots() + noteShots() + wordShots()
    }

    /** A comment that waits for the yes to new terms. */
    private fun termsOverComment(): List<Shot> =
        Shot("comments-new-terms", route = AppRoute.ChapterComments("ends", "rdr1"), typed = "What an ending.", taps = listOf("Post comment")).inOtherLooks()
            .map { if (it.language == "ro") it.copy(taps = listOf("Publică comentariul")) else it }

    /** A chapter's comments: many, none, paused and off (answers/reader-pages.json). */
    private fun commentShots(): List<Shot> {
        fun commentsOf(story: String) = AppRoute.ChapterComments(story, "rdr1")
        val many = Shot("comments", route = commentsOf("ends"))
        return listOf(
            many,
            many.copy(name = "comments-ro-large", language = "ro", textSize = LARGEST_TEXT),
            many.copy(name = "comments-night", device = Device.PhoneNight),
            many.copy(name = "comments-tablet", device = Device.Tablet),
            many.copy(name = "comments-menu", taps = listOf("More for the comment by Mara")),
            many.copy(name = "comments-reactions", taps = listOf("Add a reaction")),
            many.copy(name = "comments-reply", taps = listOf("Reply to Mara")),
            Shot("comments-none", route = commentsOf("latest")),
            Shot("comments-paused", route = commentsOf("last")),
            Shot("comments-off", route = commentsOf("classic")),
        )
    }

    /** A recipe, a guide and Cook view, whose timer starts with a tap. */
    private fun cookingShots(): List<Shot> {
        fun chapterOf(story: String) = AppRoute.Chapter(story, "rdr1")
        val recipe = Shot("recipe", route = chapterOf("recipe"), hasPhoto = true)
        val steps = Shot("recipe-steps", route = chapterOf("recipe-steps"), taps = listOf(GO_THERE), hasPhoto = true)
        val guide = Shot("guide", route = chapterOf("guide"), hasPhoto = true)
        val cook = Shot("cook-view", route = chapterOf("recipe-cook"), taps = listOf(GO_THERE, "Cook view", "Next step"))
        return listOf(
            recipe,
            recipe.copy(name = "recipe-night", device = Device.PhoneNight),
            recipe.copy(name = "recipe-ro-large", language = "ro", textSize = LARGEST_TEXT),
            recipe.copy(name = "recipe-more-servings", taps = listOf("More servings", "More servings")),
            steps,
            Shot("recipe-end", route = chapterOf("recipe-end"), taps = listOf(GO_THERE)),
            guide,
            guide.copy(name = "guide-large", textSize = LARGEST_TEXT),
            Shot("guide-steps", route = chapterOf("guide-steps"), taps = listOf(GO_THERE), hasPhoto = true),
            cook,
            cook.copy(name = "cook-view-timer", taps = cook.taps + "Start 5\u00a0min"),
            cook.copy(name = "cook-view-other-timer", taps = cook.taps + listOf("Start 5\u00a0min", "Next step")),
            cook.copy(name = "cook-view-night", device = Device.PhoneNight),
            cook.copy(name = "cook-view-large", textSize = LARGEST_TEXT, device = Device.SmallPhone),
        )
    }

    /** The shared parts on one page, on each size, at night and with the largest text. */
    private fun partsShots(): List<Shot> = listOf(
        Shot("parts", testPage = TestPage.Parts),
        Shot("parts-night", testPage = TestPage.Parts, device = Device.PhoneNight),
        Shot("parts-small", testPage = TestPage.Parts, device = Device.SmallPhone),
        Shot("parts-tablet", testPage = TestPage.Parts, device = Device.Tablet),
        Shot("parts-large", testPage = TestPage.Parts, textSize = LARGEST_TEXT),
        Shot("covers-hard-titles", testPage = TestPage.Covers, device = Device.Tablet),
    )

    /** The main screens at night, on a small phone, on a tablet, in Romanian and with the largest text. */
    private fun mainScreensInOtherLooks(): List<Shot> =
        memberShots().filter { it.name in MAIN_SCREENS }.flatMap { shot ->
            listOf(
                shot.copy(name = "${shot.name}-night", device = Device.PhoneNight),
                shot.copy(name = "${shot.name}-small", device = Device.SmallPhone),
                shot.copy(name = "${shot.name}-tablet", device = Device.Tablet),
                shot.copy(name = "${shot.name}-ro", language = "ro"),
                shot.copy(name = "${shot.name}-large", textSize = LARGEST_TEXT),
            )
        }

    /**
     * The main screens in the languages of S1-E18-15. German and the Nordic
     * languages have long words in one piece, French and Portuguese long phrases, so they are also
     * drawn on the smallest phone and with the largest text.
     */
    private fun mainScreensInNewLanguages(): List<Shot> =
        memberShots().filter { it.name in MAIN_SCREENS }.flatMap { shot ->
            listOf(
                shot.copy(name = "${shot.name}-sv-large", language = "sv", textSize = LARGEST_TEXT),
                shot.copy(name = "${shot.name}-nb-small", language = "nb", device = Device.SmallPhone),
                shot.copy(name = "${shot.name}-da", language = "da"),
                shot.copy(name = "${shot.name}-de-large", language = "de", textSize = LARGEST_TEXT),
                shot.copy(name = "${shot.name}-fr-small", language = "fr", device = Device.SmallPhone),
                shot.copy(name = "${shot.name}-es", language = "es"),
                shot.copy(name = "${shot.name}-it", language = "it"),
                shot.copy(name = "${shot.name}-pt-small", language = "pt", device = Device.SmallPhone),
            )
        }

    /** Messages, forums and classes with long German words in the largest text, and long French ones on the smallest phone. */
    private fun inLongLanguages(shots: List<Shot>): List<Shot> =
        shots.filter { it.name in TALKING_SCREENS }.flatMap { shot ->
            listOf(
                shot.copy(name = "${shot.name}-de-large", language = "de", textSize = LARGEST_TEXT),
                shot.copy(name = "${shot.name}-fr-small", language = "fr", device = Device.SmallPhone),
            )
        }

    /** The menu at the side of a tablet, open, closed and upright, with the pages beside it (S1-E16-18g). */
    private fun tabletShots(): List<Shot> {
        val home = Shot("tablet-home", device = Device.Tablet)
        val closed = home.copy(name = "tablet-home-closed", taps = listOf("Close menu"))
        val story = Shot("tablet-story", route = AppRoute.Story("sample-1"), device = Device.Tablet)
        val upright = listOf(
            Shot("upright-home"),
            Shot("upright-library", TopLevelDestination.Library),
            Shot("upright-story", route = AppRoute.Story("sample-1")),
            Shot("upright-reader", route = AppRoute.Chapter("sample-1", "smp00101")),
            Shot("upright-report", route = AppRoute.Writer("adult_writer"), taps = listOf("More options", "Report", "Other")),
            Shot("upright-large", textSize = LARGEST_TEXT),
        )
        return listOf(
            home.copy(name = "tablet-home-night", device = Device.TabletNight),
            home.copy(name = "tablet-home-romanian", language = "ro"),
            home.copy(name = "tablet-home-largest", textSize = LARGEST_TEXT),
            closed,
            closed.copy(name = "tablet-home-closed-night", device = Device.TabletNight),
            home.copy(name = "tablet-home-opened-again", taps = listOf("Close menu", "Open menu")),
            home.copy(name = "tablet-search", taps = listOf("Search")),
            home.copy(name = "tablet-foot", isAtFoot = true),
            story.copy(name = "tablet-story-foot", isAtFoot = true),
            Shot("tablet-reader", route = AppRoute.Chapter("sample-1", "smp00101"), device = Device.Tablet),
            Shot("tablet-trending", route = AppRoute.StoryList(StoryListKind.Trending), device = Device.Tablet),
            Shot("tablet-settings", TopLevelDestination.Profile, AppRoute.Settings, Device.Tablet),
        ) + upright.map { it.copy(device = Device.UprightTablet) } + writerOnTablet()
    }

    /** The Write tab, a story's chapters, the editor and the writing prompts beside the menu. */
    private fun writerOnTablet(): List<Shot> {
        val write = Shot("tablet-write", TopLevelDestination.Write, device = Device.Tablet)
        val editor = write.copy(name = "tablet-editor", route = AppRoute.ChapterEditor("smp00507"))
        return listOf(
            write,
            write.copy(name = "upright-write", device = Device.UprightTablet),
            write.copy(name = "tablet-write-chapters", route = AppRoute.StoryChapters("sample-5")),
            write.copy(name = "tablet-write-chapter-delete", route = AppRoute.StoryChapters("sample-5"), taps = listOf(MENU_OF_DRAFT, "Delete chapter")),
            editor,
            editor.copy(name = "upright-editor", device = Device.UprightTablet),
            write.copy(name = "tablet-write-night", device = Device.TabletNight),
            write.copy(name = "tablet-write-closed", taps = listOf("Close story list")),
            write.copy(name = "tablet-write-both-closed", taps = listOf("Close story list", "Close menu")),
            write.copy(name = "tablet-write-largest", textSize = LARGEST_TEXT),
            write.copy(name = "tablet-write-de-largest", language = "de", textSize = LARGEST_TEXT),
            editor.copy(name = "tablet-editor-ro-closed", language = "ro", taps = listOf("Închide lista de povești")),
            write.copy(name = "tablet-prompts", route = AppRoute.EarlierPrompts()),
        )
    }

    /** Every screen a member can open. */
    private fun memberShots(): List<Shot> = listOf(
        Shot("home"),
        Shot("library", TopLevelDestination.Library),
        Shot("write", TopLevelDestination.Write),
        Shot("write-chapters", TopLevelDestination.Write, AppRoute.StoryChapters("sample-5")),
        chapterMenu,
        chapterMenu.copy(name = "write-chapter-menu-draft", taps = listOf(MENU_OF_DRAFT)),
        chapterMenu.copy(name = "write-chapter-delete", taps = listOf(MENU_OF_DRAFT, "Delete chapter")),
        chapterMenu.copy(name = "write-chapter-move", taps = chapterMenu.taps + "Move later"),
        Shot("editor", TopLevelDestination.Write, AppRoute.ChapterEditor("smp00507")),
        Shot("editor-list", TopLevelDestination.Write, AppRoute.ChapterEditor("smp01007")),
        Shot("profile", TopLevelDestination.Profile),
        Shot("story", route = AppRoute.Story("sample-1")),
        Shot("story-contents", route = AppRoute.StoryContents("sample-1")),
        Shot("reader", route = AppRoute.Chapter("sample-1", "smp00101")),
        Shot("reader-poem", route = AppRoute.Chapter("sample-7", "smp00701")),
        Shot("reader-play", route = AppRoute.Chapter("sample-9", "smp00901")),
        Shot("writer", route = AppRoute.Writer("adult_writer")),
        Shot("writer-shelves", route = AppRoute.WriterShelves("adult_writer")),
        Shot("list-trending", route = AppRoute.StoryList(StoryListKind.Trending)),
        Shot("browse", route = AppRoute.Browse),
        Shot("browse-foot", route = AppRoute.Browse, isAtFoot = true),
        Shot("browse-night", route = AppRoute.Browse, device = Device.PhoneNight),
        Shot("browse-foot-tablet", route = AppRoute.Browse, device = Device.Tablet, isAtFoot = true),
        Shot("browse-upright", route = AppRoute.Browse, device = Device.UprightTablet),
        Shot("browse-foot-large", route = AppRoute.Browse, textSize = LARGEST_TEXT, isAtFoot = true),
        Shot("browse-countries", route = AppRoute.Browse, taps = listOf("Popular in: Romania")),
        Shot("list-popular", route = AppRoute.StoryList(StoryListKind.Popular, "RO")),
        Shot("list-fiction", route = FICTION),
        Shot("list-fiction-large", route = FICTION, textSize = LARGEST_TEXT),
        Shot("list-fiction-de-small", route = FICTION, language = "de", device = Device.SmallPhone),
        Shot("list-tag-followed", route = MYSTERY),
        Shot("list-tag-followed-night", route = MYSTERY, device = Device.PhoneNight),
        Shot("cookery", route = COOKERY),
        Shot("cookery-recipes", route = COOKERY, taps = listOf("Recipes")),
        Shot("cookery-none", route = COOKERY, taps = listOf("Recipes", "Under\u00a030\u00a0min")),
        Shot("cookery-large", route = COOKERY, textSize = LARGEST_TEXT, taps = listOf("Recipes")),
        Shot("classics", route = AppRoute.Classics),
        Shot("search", route = AppRoute.Search),
        Shot("search-typed", route = AppRoute.Search, typed = "salt"),
        Shot("search-typed-large", route = AppRoute.Search, typed = "salt", textSize = LARGEST_TEXT),
        Shot("search-typed-fr-small", route = AppRoute.Search, typed = "salt", language = "fr", device = Device.SmallPhone),
        Shot("search-results", route = AppRoute.Search, searchFor = "salt"),
        // 120 stories: the counts don't fit the tabs, so the head says the number (S1-E16-112).
        Shot("search-results-many", route = AppRoute.Search, searchFor = "mine"),
        Shot("search-results-large", route = AppRoute.Search, searchFor = "salt", textSize = LARGEST_TEXT),
        Shot("window-filter", route = AppRoute.Search, searchFor = "salt", taps = listOf("Filter")),
        Shot(
            "search-results-filtered",
            route = AppRoute.Search,
            searchFor = "salt",
            taps = listOf("Filter", "Status", "Completed", "Show 1 story"),
        ),
        Shot("search-together", route = AppRoute.Search, searchFor = "salt", taps = listOf("Together 3")),
        Shot("search-together-large", route = AppRoute.Search, searchFor = "salt", taps = listOf("Together 3"), textSize = LARGEST_TEXT),
        Shot("search-together-nothing", route = AppRoute.Search, searchFor = "zzz", taps = listOf("Together 0")),
        Shot("search-spaces", route = AppRoute.Search, searchFor = "salt", taps = listOf("Spaces 1")),
        Shot("search-spaces-night", route = AppRoute.Search, searchFor = "salt", taps = listOf("Spaces 1"), device = Device.PhoneNight),
        Shot("search-nothing-found", route = AppRoute.Search, searchFor = "zzz"),
        Shot("list-trending-large", route = AppRoute.StoryList(StoryListKind.Trending), textSize = LARGEST_TEXT),
        Shot("search-results-night", route = AppRoute.Search, searchFor = "salt", device = Device.PhoneNight),
        Shot("search-results-ro-small", route = AppRoute.Search, searchFor = "salt", language = "ro", device = Device.SmallPhone),
        Shot("shelf", TopLevelDestination.Library, AppRoute.Shelf(SHELF)),
        Shot("shelf-edit", TopLevelDestination.Library, AppRoute.EditShelf(SHELF)),
        Shot("library-history", TopLevelDestination.Library, taps = listOf("History")),
        Shot("library-reading", TopLevelDestination.Library, AppRoute.LibraryList("reading")),
        Shot("following", TopLevelDestination.Library, AppRoute.Following),
        Shot("settings", TopLevelDestination.Profile, AppRoute.Settings),
    )

    /** The windows that come from the bottom, opened as a member opens them. */
    private fun windowShots(): List<Shot> {
        val writer = Shot("window-report", route = AppRoute.Writer("adult_writer"), taps = listOf("More options", "Report"))
        val text = Shot("window-text", route = AppRoute.Chapter("sample-1", "smp00101"), taps = listOf("Text size, page and font"))
        val shelf = Shot("window-new-shelf", TopLevelDestination.Library, taps = listOf("New shelf"))
        return listOf(
            writer,
            writer.copy(name = "window-report-night", device = Device.PhoneNight),
            writer.copy(name = "window-report-other-country", taps = writer.taps + listOf("Wrong country? Romania", "Brazil")),
            writer.copy(name = "window-report-countries", taps = writer.taps + "Wrong country? Romania"),
            writer.copy(name = "window-report-no-reason", taps = writer.taps + "Send report"),
            writer.copy(name = "window-report-copied", taps = writer.taps + listOf("Copied from a published work", "Continue")),
            writer.copy(name = "window-report-large", taps = writer.taps + "Other", textSize = LARGEST_TEXT),
            writer.copy(name = "window-block", taps = listOf("More options", "Block @adult_writer")),
            text,
            text.copy(name = "window-text-large", textSize = LARGEST_TEXT),
            shelf,
            shelf.copy(name = "window-new-shelf-tablet", device = Device.Tablet),
            Shot("window-delete-shelf", TopLevelDestination.Library, AppRoute.EditShelf(SHELF), taps = listOf("Delete shelf")),
        )
    }

    /** The Inbox: notifications, chats, requests and each way a chat can stand (S1-E16-23). */
    private fun inboxShots(): List<Shot> {
        val notes = Shot("inbox", route = AppRoute.Inbox)
        val chats = Shot("inbox-chats", route = AppRoute.Inbox, taps = listOf("Messages"))
        val requests = Shot("inbox-requests", route = AppRoute.MessageRequests)
        val chat = Shot("chat", route = AppRoute.Chat("inkwolf"))
        val fromTheTeam = Shot("team-message", route = AppRoute.TeamMessage("note-team"))
        // An open menu is a window that the pictures don't show.
        return listOf(
            notes,
            Shot("tablet-inbox-member", device = Device.Tablet),
            Shot("tablet-inbox-closed", device = Device.Tablet, taps = listOf("Close menu")),
            chat.copy(name = "tablet-chat", device = Device.Tablet),
            chat.copy(name = "tablet-chat-night", device = Device.TabletNight),
            chat.copy(name = "tablet-chat-closed", device = Device.Tablet, taps = listOf("Close chat list")),
            chat.copy(name = "tablet-chat-largest", device = Device.Tablet, textSize = LARGEST_TEXT),
            chats.copy(name = "tablet-inbox-chats", device = Device.Tablet),
            requests.copy(name = "tablet-requests", device = Device.Tablet),
            notes.copy(name = "inbox-night", device = Device.PhoneNight),
            notes.copy(name = "inbox-ro-small", language = "ro", device = Device.SmallPhone),
            notes.copy(name = "inbox-large", textSize = LARGEST_TEXT),
            chats,
            chats.copy(name = "inbox-chats-large", textSize = LARGEST_TEXT),
            chats.copy(name = "inbox-new-chat", taps = listOf("Messages", "New chat")),
            requests,
            requests.copy(name = "inbox-requests-large", textSize = LARGEST_TEXT),
            chat,
            Shot("book-chat", route = AppRoute.Inbox, device = Device.FoldableNight, taps = listOf("Messages", "@inkwolf"), isBent = true),
            chat.copy(name = "chat-night", device = Device.PhoneNight),
            chat.copy(name = "chat-large", textSize = LARGEST_TEXT),
            chat.copy(name = "chat-delete", taps = listOf("More options", "Delete chat")),
            fromTheTeam,
            fromTheTeam.copy(name = "team-message-night", device = Device.PhoneNight),
            fromTheTeam.copy(name = "team-message-ro-large", language = "ro", textSize = LARGEST_TEXT),
            fromTheTeam.copy(name = "team-message-tablet", device = Device.Tablet),
            fromTheTeam.copy(name = "team-message-delete", taps = listOf("Delete message")),
            fromTheTeam.copy(name = "team-message-gone", route = AppRoute.TeamMessage("note-gone")),
        ) + listOf("mircea.p", "poppy", "moth", "mira", "adult_writer", "nobody").map {
            Shot("chat-with-$it", route = AppRoute.Chat(it))
        }
    }

    /** A foldable phone half open like a book: the list at the left, its open row's page at the right (S1-E16-39). */
    private fun bookShots(): List<Shot> {
        val home = Shot("book-home", taps = listOf("The Salt Mine Choir"), device = Device.Foldable, isBent = true)
        return listOf(
            home,
            home.copy(name = "book-home-de-large", language = "de", textSize = LARGEST_TEXT, device = Device.SmallFoldable),
            home.copy(name = "book-contents", route = AppRoute.StoryContents("sample-1"), taps = listOf("1. The first Thursday")),
            home.copy(name = "book-guides", route = AppRoute.Guides, taps = listOf("How to start a story"), device = Device.SmallFoldable),
        )
    }

    /** Forums and spaces (answers/forums.json, written by hand). */
    private fun forumShots(): List<Shot> {
        val together = Shot("together", route = AppRoute.Together)
        val forum = Shot("forum", route = AppRoute.Forum("writing-help"))
        val newThread = forum.copy(name = "forum-new-thread", taps = listOf("New thread"))
        val thread = Shot("thread", route = AppRoute.Thread(THREAD, post = 1))
        val locked = Shot("thread-locked", route = AppRoute.Thread(LOCKED_THREAD))
        val spaces = Shot("spaces", route = AppRoute.Spaces)
        val space = Shot("space", route = AppRoute.Space("fantasy"))
        val search = Shot("forum-search", route = AppRoute.ForumSearch(), searchFor = "present tense")
        return listOf(together, forum, newThread, thread, locked, spaces, space, search).flatMap(::inEveryLook) + listOf(
            Shot("home-with-together"),
            together.copy(name = "together-foot", isAtFoot = true),
            together.copy(name = "together-unfolded", taps = listOf("Show 2 more"), isAtFoot = true),
            Shot("tablet-together", device = Device.Tablet, taps = listOf("Together")),
            thread.copy(name = "tablet-thread", device = Device.Tablet),
            newThread.copy(name = "tablet-new-thread", device = Device.Tablet),
            Shot("forum-empty", route = AppRoute.Forum("playwrights")),
            Shot("forum-missing", route = AppRoute.Forum("nowhere")),
            newThread.copy(name = "forum-new-thread-problems", taps = listOf("New thread", "Post")),
            thread.copy(name = "thread-foot", isAtFoot = true),
            thread.copy(name = "thread-quote", taps = listOf("Reply")),
            Shot("thread-mark-answer", route = AppRoute.Thread(OWN_THREAD, post = 1), taps = listOf("More for post 2")),
            Shot("thread-edit-first-post", route = AppRoute.Thread(OWN_THREAD, post = 1), taps = listOf("More for post 1", "Edit")),
            Shot("thread-in-a-space-to-join", route = AppRoute.Thread(SPACE_THREAD)),
            Shot("forum-search-nothing", route = AppRoute.ForumSearch(), searchFor = "tence"),
            Shot("space-search", route = AppRoute.SpaceSearch, searchFor = "poetry"),
            spaces.copy(name = "spaces-create", taps = listOf("Create a space")),
            space.copy(name = "space-new-thread", taps = listOf("New thread")),
        ) + listOf("poetry-ro", "asked", "under-16", "class-9b", "blocked").map { Shot("space-$it", route = AppRoute.Space(it)) }
    }

    /** Classes and certificates (answers/classes.json, written by hand). */
    private fun classShots(): List<Shot> {
        val code = Shot("class-code", route = AppRoute.JoinClass())
        val invite = Shot("class-invite", route = AppRoute.JoinClass("AB12CD34"))
        val pupil = Shot("class-pupil", route = AppRoute.Space("class-8b"))
        val stories = Shot("class-stories", route = AppRoute.ClassStories("class-8b"))
        val certificates = Shot("certificates", route = AppRoute.Certificates)
        val certificate = Shot("certificate", route = AppRoute.Certificate("won"))
        fun chapter(name: String, code: String, button: String) =
            Shot(name, route = AppRoute.Chapter("sample-1", code), taps = listOf(button), isAtFoot = true)
        val give = chapter("points-give", "classmate", "Give class points")
        return listOf(code, invite, pupil, stories, certificates, certificate).flatMap(::inEveryLook) + listOf(
            code.copy(name = "class-code-empty", taps = listOf("Find the class")),
            code.copy(name = "class-code-teacher", taps = listOf("Create a class space")),
            Shot("class-code-ended", route = AppRoute.JoinClass("OLD")),
            pupil.copy(name = "class-pupil-foot", isAtFoot = true),
            Shot("class-teacher", route = AppRoute.Space("class-7a")),
            Shot("class-winner", route = AppRoute.Space("class-won")),
            stories.copy(name = "class-stories-share", taps = listOf("Share a story")),
            Shot("class-stories-none", route = AppRoute.ClassStories("class-7a")),
            give,
            give.copy(name = "points-give-large", textSize = LARGEST_TEXT),
            give.copy(name = "points-give-night", device = Device.PhoneNight),
            chapter("points-received", "writer", "Points received"),
            chapter("points-teacher", "teacher", "Teacher points: 7"),
            Shot("certificate-revoked", route = AppRoute.Certificate("revoked")),
            Shot("certificate-contest", route = AppRoute.Certificate("contest")),
        )
    }

    /** The prompts of the weeks: this one, a campaign without stories and an earlier one. The library has its own walk. */
    private fun promptShots(): List<Shot> {
        val weeks = Shot("prompts-weeks", route = AppRoute.EarlierPrompts())
        return listOf(weeks, weeks.copy(name = "prompts-earlier", route = AppRoute.EarlierPrompts("prompt-earlier"))).flatMap(::inEveryLook) +
            listOf(Shot("prompts-writer-tab", TopLevelDestination.Write, isAtFoot = true))
    }

    /** The writing guides, with the website's own first ones as they went live. */
    private fun guideShots(): List<Shot> {
        val guides = Shot("writing-guides", route = AppRoute.Guides)
        val guide = Shot("writing-guide", route = AppRoute.Guide("how-to-start-a-story"))
        val end = guide.copy(name = "writing-guide-end", isAtFoot = true)
        return listOf(guides, guide, end).flatMap(::inEveryLook) + listOf(
            guides.copy(name = "writing-guides-hub", taps = listOf("Writers’ hub"), isAtFoot = true),
            guide.copy(name = "writing-guide-text", taps = listOf("Text size, page and font")),
            Shot("writing-guide-missing", route = AppRoute.Guide("nowhere")),
        ) + guideBlockShots()
    }

    /** A guide with every block, a challenge and its sample; the blocks are ours, not a live guide's (S1-E16-45). */
    private fun guideBlockShots(): List<Shot> {
        val top = Shot("guide-blocks", route = AppRoute.Guide("same-person"))
        val end = top.copy(name = "guide-blocks-end", isAtFoot = true)
        val sample = end.copy(name = "guide-blocks-sample", taps = listOf("See how I did it"))
        return listOf(top, end, sample).flatMap { shot ->
            listOf(
                shot,
                shot.copy(name = "${shot.name}-night", device = Device.PhoneNight),
                shot.copy(name = "${shot.name}-large", device = Device.SmallPhone, textSize = LARGEST_TEXT),
            )
        } + listOf(
            top.copy(name = "guide-blocks-tall", device = Device.TallPhone),
            top.copy(name = "guide-blocks-tablet", device = Device.Tablet),
            sample.copy(name = "guide-blocks-sample-tall", device = Device.TallPhone),
        )
    }

    /** By day, at night, on a small phone in Romanian, and with the largest text. */
    private fun inEveryLook(shot: Shot): List<Shot> = listOf(
        shot,
        shot.copy(name = "${shot.name}-night", device = Device.PhoneNight),
        shot.copy(name = "${shot.name}-ro-small", language = "ro", device = Device.SmallPhone, taps = shot.taps.map(IN_ROMANIAN::getValue)),
        shot.copy(name = "${shot.name}-large", textSize = LARGEST_TEXT),
    )

    /**
     * Takes [shots] as [person], and fails when a screen asked for something not recorded.
     * @param instead answers that win over the person's file; see StepsBeforeWriting.kt.
     */
    private fun photograph(person: String?, shots: List<Shot>, instead: Map<String, String> = emptyMap()) {
        val publicKey = System.getenv("RECORD_WITH_LOCAL_KEY")
        val live = publicKey?.let { LocalDatabase.open(it, person, System.getenv("RECORD_WITH_PASSWORD")) }
        val database = SampleDatabase(person ?: "visitor", live, instead)
        shots.forEach { takePicture(it, database, isSignedIn = person != null) }
        if (instead.isEmpty()) database.save()
        assertEquals(emptySet(), database.missing, "Questions without a recorded answer")
    }

    /** The ways to join, and the questions behind "Continue with email". */
    private val join = Shot("visitor-join", route = AppRoute.Join)
    private val joinForm = Shot("visitor-join-form", route = AppRoute.Join, taps = listOf("Continue with email"))

    /** The menu of a chapter that readers have. */
    private val chapterMenu =
        Shot("write-chapter-menu", TopLevelDestination.Write, AppRoute.StoryChapters("sample-5"), taps = listOf(MENU_OF_PUBLISHED))

    private companion object {
        /** The buttons that open what a picture shows, on a phone in Romanian. */
        val IN_ROMANIAN = mapOf("New thread" to "Discuție nouă")

        /** The followed threads, and one of them without a new post. */
        const val FOLLOWED_QUESTION = "my_followed_threads {\"how_many\":50}"
        const val NOTHING_NEW = """[{"title":"Jane Eyre, chapters 1 to 10","number":14,"new_count":0,"last_post_at":"2026-12-22T09:00:00+00:00"}]"""

        /** The threads of answers/forums.json. */
        const val THREAD = 12L
        const val LOCKED_THREAD = 13L
        const val SPACE_THREAD = 14L
        const val OWN_THREAD = 41L

        const val MENU_OF_PUBLISHED = "Options for 2. What the walls said"
        const val MENU_OF_DRAFT = "Options for 7. The night porter"

        /** The first words of the blurb that opens Details. */
        const val DETAILS_OF_LONG = "A choir sings 300 meters under Slănic…"

        val TALKING_SCREENS = setOf("inbox", "chat", "together", "forum", "thread", "spaces", "space", "class-code", "class-pupil", "certificates")

        val MAIN_SCREENS = setOf("home", "library", "write", "editor", "profile", "story", "reader", "writer", "search", "settings", "shelf")
    }
}
