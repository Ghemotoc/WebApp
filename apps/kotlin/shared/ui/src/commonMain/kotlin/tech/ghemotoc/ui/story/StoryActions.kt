/*
 * What a tap on the story screens can do (APPS-HUB-2).
 * Who calls it: StoryFrame makes one; the story screens and their parts call it.
 * What it calls next: StoryPageLoader for changes, the navigator for other screens.
 */
package tech.ghemotoc.ui.story

import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.reader.minutesForWords
import tech.ghemotoc.ui.reader.minutesLeft

/**
 * The actions.
 *
 * @property continueChapter opens a chapter where the reader stopped.
 * @property openDetails opens the Details window.
 * @property openEdition shows the same story in another language, by that edition's address.
 * @property openWriter opens the writer's page, or a classic writer's author page.
 * @property download opens the Download window of a classic.
 * @property report opens the Report sheet; for a visitor, the website's public form.
 * @property block opens the Block dialog.
 */
class StoryActions(
    val openChapter: (chapterCode: String) -> Unit,
    val continueChapter: (chapterCode: String) -> Unit,
    val openDetails: () -> Unit,
    val openContents: () -> Unit,
    val openEdition: (storySlug: String) -> Unit,
    val openWriter: () -> Unit,
    val openSeries: (seriesSlug: String) -> Unit,
    val pickShelf: (LibraryShelf?) -> Unit,
    val download: () -> Unit,
    val follow: (Boolean) -> Unit,
    val like: (Boolean) -> Unit,
    val share: () -> Unit,
    val report: () -> Unit,
    val block: () -> Unit,
    val thank: () -> Unit = {},
    val around: AroundActions = AroundActions({ _, _, _ -> }, {}),
)

/** The chapter the reader is at, or null before they start. */
internal val StoryPageContent.currentChapterCode: String?
    get() = library?.place?.let { continueTarget(it).chapterCode }

/**
 * The minutes left in the chapter the reader is at, worked out from the list's own word counts, so the
 * page asks the database for nothing more. Null before they start, once it is read, and without a count.
 */
val StoryPageContent.minutesLeftHere: Int?
    get() {
        val target = library?.place?.let { continueTarget(it) } ?: return null
        val words = story.chapters.firstOrNull { it.code == target.chapterCode }?.wordCount ?: return null
        return minutesLeft(minutesForWords(words), (target.percentRead ?: 0).toDouble())
    }
