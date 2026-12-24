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
private const val LARGEST_TEXT = 2f

/** A member without a story, and one whose parent hasn't agreed yet. */
private const val NEW_WRITER = "blocker"
private const val WAITING_MEMBER = "kid_14_waiting"

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [36], application = android.app.Application::class)
class ScreenPicturesTest {
    /**
     * One test for every picture on purpose: Compose keeps its frame clock for the whole run and
     * Robolectric replaces the clock between tests, so a second test would only ever draw Home.
     */
    @Test
    fun `every screen opens for a visitor and a member, on each size, at night and in other languages`() {
        photograph(person = null, visitorShots() + partsShots())
        photograph("newcomer", newcomerShots())
        stepsBeforeWriting().forEach { (answers, shots) -> photograph("newcomer", shots, answers) }
        photograph("story-pages", storyPageShots())
        photograph("reader-pages", readerShots())
        photograph(READER, memberShots() + mainScreensInOtherLooks() + mainScreensInNewLanguages() + windowShots())
        photograph("settings-pages", settingsShots())
        photograph("atlas-pages", atlasShots())
        photograph(NEW_WRITER, listOf(Shot("write-empty", TopLevelDestination.Write)))
        photograph(WAITING_MEMBER, listOf(Shot("write-off", TopLevelDestination.Write)))
        walkThroughTheEditor()
        compareOnOtherScreens()
        walkThroughPublishing()
        publishOnOtherScreens()
    }

    /** What a person without an account can open. */
    private fun visitorShots(): List<Shot> = listOf(
        Shot("visitor-home"),
        Shot("visitor-home-large", textSize = LARGEST_TEXT),
        Shot("visitor-home-ro", language = "ro"),
        Shot("visitor-home-sv", language = "sv"),
        Shot("visitor-join-nb-large", route = AppRoute.Join, language = "nb", textSize = LARGEST_TEXT),
        Shot("visitor-home-night", device = Device.PhoneNight),
        Shot("visitor-library", TopLevelDestination.Library),
        Shot("visitor-write", TopLevelDestination.Write),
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
        val long = Shot("story-long", route = AppRoute.Story("long"))
        val gate = Shot("gate-mature", route = AppRoute.Story("mature"))
        return listOf(
            long,
            long.copy(name = "story-long-ro-large", language = "ro", textSize = LARGEST_TEXT),
            long.copy(name = "story-unfolded", taps = listOf("Chapters 3 to 12")),
            long.copy(name = "story-menu", taps = listOf("More options")),
            long.copy(name = "window-details", taps = listOf(DETAILS_OF_LONG)),
            long.copy(name = "window-details-large", taps = listOf(DETAILS_OF_LONG), textSize = LARGEST_TEXT),
            Shot("story-contents-long", route = AppRoute.StoryContents("long")),
            Shot("story-two-languages", route = AppRoute.Story("two-languages")),
            Shot("story-poems", route = AppRoute.Story("poems")),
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
            Shot("reader-latest", route = chapterOf("latest")),
            translated,
            translated.copy(name = "window-read-in", taps = listOf("More options", "Read in")),
            Shot("reader-classic", route = chapterOf("classic")),
            Shot("reader-missing-language", route = chapterOf("missing")),
            historical,
            historical.copy(name = "reader-historical-large", textSize = LARGEST_TEXT),
        )
    }

    /** The shared parts on one page, on each size, at night and with the largest text. */
    private fun partsShots(): List<Shot> = listOf(
        Shot("parts", isPartsPage = true),
        Shot("parts-night", isPartsPage = true, device = Device.PhoneNight),
        Shot("parts-small", isPartsPage = true, device = Device.SmallPhone),
        Shot("parts-tablet", isPartsPage = true, device = Device.Tablet),
        Shot("parts-large", isPartsPage = true, textSize = LARGEST_TEXT),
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
        Shot("classics", route = AppRoute.Classics),
        Shot("search", route = AppRoute.Search),
        Shot("search-results", route = AppRoute.Search, searchFor = "salt"),
        Shot("search-results-large", route = AppRoute.Search, searchFor = "salt", textSize = LARGEST_TEXT),
        Shot("window-filter", route = AppRoute.Search, searchFor = "salt", taps = listOf("Filter")),
        Shot(
            "search-results-filtered",
            route = AppRoute.Search,
            searchFor = "salt",
            taps = listOf("Filter", "Status", "Completed", "Show 1 story"),
        ),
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
        const val MENU_OF_PUBLISHED = "Options for 2. What the walls said"
        const val MENU_OF_DRAFT = "Options for 7. The night porter"

        /** The first words of the blurb that opens Details. */
        const val DETAILS_OF_LONG = "A choir sings 300 meters under Slănic…"

        val MAIN_SCREENS = setOf("home", "library", "write", "editor", "profile", "story", "reader", "writer", "search", "settings", "shelf")
    }
}
