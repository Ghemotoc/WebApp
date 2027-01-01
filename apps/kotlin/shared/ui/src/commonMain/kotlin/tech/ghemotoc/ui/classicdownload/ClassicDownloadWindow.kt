/*
 * The window that makes a file of a classic: what and which format, the count while it is made,
 * then open or save (S1-E16-32; boards B29b to B29n).
 * Who calls it: StoryFrame, for the Download button of a story's page.
 * What it calls next: ClassicBookMaker for the file; DownloadSteps.kt draws each step.
 *
 * Nothing is saved before the reader chooses, and leaving the window while it works stops the work.
 */
package tech.ghemotoc.ui.classicdownload

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.data.ClassicDownloadRepository
import tech.ghemotoc.ui.bookfile.BookFormat
import tech.ghemotoc.ui.bookfile.forget
import tech.ghemotoc.ui.bookfile.notSavedWords
import tech.ghemotoc.ui.bookfile.rememberClassicBookMaker
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.platform.KeepScreenOn
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.classicDownload__title
import tech.ghemotoc.ui.story.StoryPageContent
import tech.ghemotoc.ui.story.currentChapterCode
import tech.ghemotoc.ui.story.publishedChapters

/**
 * What a file is made from.
 *
 * @property facts what the database said about the book when the button was drawn.
 */
internal class DownloadableBook(
    val story: StoryPageAnswer,
    val facts: ClassicDownloadAnswer,
    val repository: ClassicDownloadRepository,
)

/**
 * The window.
 *
 * @param onSaved gets the name of a file the reader saved; the window has to close then.
 */
@Composable
internal fun ClassicDownloadWindow(
    content: StoryPageContent,
    book: DownloadableBook,
    onClose: () -> Unit,
    onSaved: (fileName: String) -> Unit,
) {
    val story = book.story
    var picks by rememberSaveable(stateSaver = DownloadPicksSaver) {
        mutableStateOf(firstPicks(story.publishedChapters, content.currentChapterCode, BookFormat.entries))
    }
    var phase by rememberSaveable(stateSaver = DownloadPhaseSaver) { mutableStateOf<DownloadPhase>(DownloadPhase.Choosing) }
    var isPickingChapter by rememberSaveable { mutableStateOf(false) }
    var arrived by remember { mutableIntStateOf(0) }

    if (phase == DownloadPhase.Making) {
        MakeTheFile(book, picks, onArrived = { arrived = it }, onEnd = { phase = it })
    }
    if (isPickingChapter) {
        ChapterPickWindow(story, picks.chapterCode, onClose = { isPickingChapter = false }) {
            picks = picks.copy(chapterCode = it)
            isPickingChapter = false
        }
        return
    }
    val steps = DownloadSteps(
        story = story,
        picks = picks,
        formats = BookFormat.entries,
        arrived = arrived,
        onPick = { picks = it },
        onOpenChapters = { isPickingChapter = true },
        onStart = { format ->
            picks = picks.copy(format = format)
            arrived = 0
            phase = DownloadPhase.Making
        },
        onStop = { phase = DownloadPhase.Choosing },
        onSaved = onSaved,
    )
    PhaseWindow(phase, steps, onClose)
}

/** The step on screen. A tap outside does nothing while the file is being made: it would lose the work. */
@Composable
private fun PhaseWindow(phase: DownloadPhase, steps: DownloadSteps, onClose: () -> Unit) {
    val close = {
        // The iPhone copied the file to where the reader put it, so the app's own copy can go.
        if (phase is DownloadPhase.Ready && isApplePhone) forget(phase.file)
        onClose()
    }
    var isNotSaved by remember(phase) { mutableStateOf(false) }
    var hasNoApp by remember(phase) { mutableStateOf(false) }
    WindowPage(
        stringResource(Res.string.classicDownload__title, steps.story.title),
        onClose = close,
        buttons = stepButtons(phase, steps, hasNoApp, onNoApp = { hasNoApp = true }, onNotSaved = { isNotSaved = it }),
        problem = if (isNotSaved) notSavedWords() else null,
        closesOnTapOutside = phase != DownloadPhase.Making,
        contentKey = phase::class.simpleName,
    ) { StepContent(phase, steps, hasNoApp) }
}

/** Makes the file for as long as this is part of the page, with the screen on. */
@Composable
private fun MakeTheFile(book: DownloadableBook, picks: DownloadPicks, onArrived: (Int) -> Unit, onEnd: (DownloadPhase) -> Unit) {
    // The maker holds the cover, a large picture, so it is only here while it works.
    val maker = rememberClassicBookMaker(book.story, book.repository)
    KeepScreenOn()
    LaunchedEffect(Unit) {
        var arrived = 0
        val result = maker.make(book.facts, picks.choice) {
            arrived = it
            onArrived(it)
        }
        onEnd(phaseAfter(result, picks.isWholeBook, arrived))
    }
}
