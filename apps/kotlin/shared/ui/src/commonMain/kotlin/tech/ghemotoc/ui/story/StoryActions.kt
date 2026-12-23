/*
 * What a tap on the story screens can do (APPS-HUB-2).
 * Who calls it: StoryFrame makes one; the story screens and their parts call it.
 * What it calls next: StoryPageLoader for changes, the navigator for other screens.
 */
package tech.ghemotoc.ui.story

import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.home.continueTarget

/**
 * The actions.
 *
 * @property openWriter opens the writer's page; a classic's author has none.
 * @property report opens the Report sheet; for a visitor, the website's public form.
 * @property block opens the Block dialog.
 */
class StoryActions(
    val openChapter: (chapterCode: String) -> Unit,
    val openAbout: () -> Unit,
    val openContents: () -> Unit,
    val openWriter: () -> Unit,
    val pickShelf: (LibraryShelf?) -> Unit,
    val follow: (Boolean) -> Unit,
    val share: () -> Unit,
    val report: () -> Unit,
    val block: () -> Unit,
)

/** The chapter the reader is at, or null before they start. */
internal val StoryPageContent.currentChapterCode: String?
    get() = library?.place?.let { continueTarget(it).chapterCode }
