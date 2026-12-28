/*
 * The notes on one paragraph, in a window over the chapter (S1-E16-36; boards B03, B10 and B13).
 * Who calls it: ReaderScreen, when a member opens the number beside a paragraph or presses its words.
 * What it calls next: the same CommentsLoader, rows and field as the chapter's comments; WordsWindow
 * to choose the sentences a note is on; ReportSheet and PostingWindows over it.
 */
package tech.ghemotoc.ui.notes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.comments.CommentActing
import tech.ghemotoc.ui.comments.CommentNoticeLine
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.comments.CommentsLoader
import tech.ghemotoc.ui.comments.CommentsPage
import tech.ghemotoc.ui.comments.CommentsViewModel
import tech.ghemotoc.ui.comments.FieldOrReason
import tech.ghemotoc.ui.comments.NoteRows
import tech.ghemotoc.ui.comments.isOpen
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.posting.PostingWindows
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.comments__paragraph__emptyTitle
import tech.ghemotoc.ui.resources.comments__paragraph__loading
import tech.ghemotoc.ui.resources.comments__paragraph__notesTitle
import tech.ghemotoc.ui.resources.comments__paragraph__notesTitleLoading
import tech.ghemotoc.ui.resources.comments__paragraph__writerAnswered
import tech.ghemotoc.ui.resources.comments__part__chooseLines
import tech.ghemotoc.ui.resources.comments__part__chooseSentences
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * A paragraph whose notes are open.
 *
 * @property chapter with the paragraph as its place.
 * @property lines what a reader can choose in it.
 * @property isPoem the lines are a poem's.
 * @property isAnswered its writer answered there.
 * @property startWith the sentence the reader pressed, or null.
 */
class OpenNotes(
    val chapter: CommentedChapter,
    val lines: List<TextLine>,
    val isPoem: Boolean,
    val isAnswered: Boolean,
    val startWith: Int?,
)

/** The window. @param onClose also asks for the numbers again. */
@Composable
internal fun NotesWindow(open: OpenNotes, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val chapter = open.chapter
    val key = "notes-${chapter.storySlug}-${chapter.chapterCode}-${chapter.place}-$language"
    val notes = viewModel(key = key) { CommentsViewModel(backend, language, chapter, openAt = null) }.comments
    val state by notes.loader.state.collectAsStateWithLifecycle()
    val acting by notes.acting.collectAsStateWithLifecycle()
    var isChoosing by rememberSaveable { mutableStateOf(false) }
    var reported by remember { mutableStateOf<ReportedItem?>(null) }

    StartWithSentence(open, notes)
    if (isChoosing) {
        WordsWindow(open.lines, open.isPoem, acting.words, onChoose = notes::choose, onClose = { isChoosing = false })
    } else {
        val page = (state as? ScreenState.Ready)?.value
        WindowPage(
            windowTitle(page),
            onClose,
            foot = page?.let { { NotesFoot(open, it, acting, notes, onChoose = { isChoosing = true }) } },
        ) {
            NotesState(open, state, acting, notes, onReport = { reported = it })
        }
    }
    acting.question?.let { question ->
        PostingWindows(question, language, notes::changeText, notes::sendAnyway, notes::finishRules)
    }
    reported?.let { ReportSheet(it, onClose = { reported = null }) }
}

/** Puts the note on the sentence that was pressed, once, and reads what came in since the last visit. */
@Composable
private fun StartWithSentence(open: OpenNotes, notes: CommentsLoader) {
    var hasStarted by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(notes) {
        if (hasStarted) return@LaunchedEffect
        hasStarted = true
        notes.loader.refreshQuietly()
        // The only sentence of a paragraph is the paragraph itself.
        val pressed = open.startWith?.takeIf { open.lines.size > 1 } ?: return@LaunchedEffect
        notes.choose(chosenWords(open.lines, setOf(pressed), open.isPoem))
    }
}

/** "3 notes", or "Notes" until they are read and while there are none. */
@Composable
private fun windowTitle(page: CommentsPage?): String {
    val total = page?.answer?.total ?: 0
    return if (total == 0) {
        stringResource(Res.string.comments__paragraph__notesTitleLoading)
    } else {
        pluralStringResource(Res.plurals.comments__paragraph__notesTitle, total, total)
    }
}

/** The notes, or why they aren't there. */
@Composable
private fun ColumnScope.NotesState(
    open: OpenNotes,
    state: ScreenState<CommentsPage>,
    acting: CommentActing,
    notes: CommentsLoader,
    onReport: (ReportedItem) -> Unit,
) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        is ScreenState.Loading -> LoadingPlaceholder(stringResource(Res.string.comments__paragraph__loading)) { RowsSkeleton() }
        is ScreenState.Problem -> CouldNotLoad(state.problem, failedTries, notes.loader::tryAgain)
        ScreenState.Empty -> CenteredHint(stringResource(Res.string.comments__paragraph__emptyTitle))
        is ScreenState.Ready -> {
            if (state.value.answer.comments.isEmpty()) {
                CenteredHint(stringResource(Res.string.comments__paragraph__emptyTitle))
                return
            }
            if (open.isAnswered) HintLine(stringResource(Res.string.comments__paragraph__writerAnswered))
            NoteRows(state.value, acting, notes, onReport)
        }
    }
}

/** What became of the last change, the way to choose words, and the field. */
@Composable
private fun NotesFoot(open: OpenNotes, page: CommentsPage, acting: CommentActing, notes: CommentsLoader, onChoose: () -> Unit) {
    // One sentence has nothing to choose, and an answer to somebody isn't on words of its own.
    val canChoose = page.isMember && page.answer.isOpen && open.lines.size > 1 && acting.replyTo == null
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        // The window already keeps clear of the screen's edges.
        Box(Modifier.consumeWindowInsets(WindowInsets.safeDrawing)) { CommentNoticeLine(acting, notes) }
        if (canChoose) {
            val words = if (open.isPoem) Res.string.comments__part__chooseLines else Res.string.comments__part__chooseSentences
            LinkButton(stringResource(words), onChoose)
        }
        FieldOrReason(page, acting, notes)
    }
}
