/*
 * A chapter's comments (S1-E16-36; board X13).
 * Who calls it: RouteScreen, for the route ChapterComments: the chip at a chapter's end, and links
 * to a comment. It takes the whole phone, like a thread. ReaderScreen draws the panel on a wide tablet.
 * What it calls next: CommentRows for the comments, CommentFoot for the field, PostingWindows for
 * the questions before a comment goes out, ReportSheet.
 */
package tech.ghemotoc.ui.comments

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.imePadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.NoticeAction
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SidePanel
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.posting.PostingWindows
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__undo
import tech.ghemotoc.ui.resources.comments__comment__deletedUndo
import tech.ghemotoc.ui.resources.comments__downvote__failures__other
import tech.ghemotoc.ui.resources.comments__downvote__failures__read_only
import tech.ghemotoc.ui.resources.comments__downvote__sent
import tech.ghemotoc.ui.resources.comments__reactions__failures__other
import tech.ghemotoc.ui.resources.comments__reactions__failures__read_only
import tech.ghemotoc.ui.resources.comments__section__eyebrow
import tech.ghemotoc.ui.resources.comments__section__loadFailed
import tech.ghemotoc.ui.resources.comments__section__resumeFailed
import tech.ghemotoc.ui.resources.comments__section__resumeNotActive
import tech.ghemotoc.ui.state.RepeatWhileInView
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.terms.TermsWindow
import tech.ghemotoc.ui.terms.termsCheck

/** How often the comments are asked for while they are in view. */
private const val COMMENTS_REFRESH_MILLIS = 60_000L

/**
 * The page.
 *
 * @param openAt the comment to open at, or null for the top.
 * @param modifier size and padding from the frame.
 */
@Composable
fun CommentsScreen(chapter: CommentedChapter, openAt: String?, modifier: Modifier = Modifier) {
    val comments = rememberComments(chapter, openAt)
    val name = stringResource(Res.string.comments__section__eyebrow)
    CommentsWithWindows(comments) { state, acting, onReport ->
        Box(modifier) {
            ListPage(
                Modifier.imePadding(),
                bar = { ScreenTopBar(name) },
                foot = state.page?.let { { CommentFoot(it, acting, comments) } },
            ) { CommentsState(state, name, acting, comments, onReport) }
            CommentNoticeLine(acting, comments, Modifier.align(Alignment.BottomCenter))
        }
    }
}

/** The same comments beside their chapter on a wide tablet (board B03). @param onClose closes the panel. */
@Composable
internal fun CommentsPanel(chapter: CommentedChapter, onClose: () -> Unit) {
    val comments = rememberComments(chapter, openAt = null)
    val name = stringResource(Res.string.comments__section__eyebrow)
    CommentsWithWindows(comments) { state, acting, onReport ->
        // An empty page already says that comments are off.
        val page = state.page?.takeIf { it.answer.isOn || it.answer.total > 0 }
        SidePanel(name, onClose, foot = page?.let { { FieldOrReason(it, acting, comments) } }) {
            CommentsState(state, name, acting, comments, onReport)
            CommentNoticeLine(acting, comments, Modifier.align(Alignment.BottomCenter))
        }
    }
}

private val ScreenState<CommentsPage>.page: CommentsPage? get() = (this as? ScreenState.Ready)?.value

/** The comments of [chapter], which a page and a panel keep apart. */
@Composable
private fun rememberComments(chapter: CommentedChapter, openAt: String?): CommentsLoader {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val key = "comments-${chapter.storySlug}-${chapter.chapterCode}-$openAt-$language"
    return viewModel(key = key) { CommentsViewModel(backend, language, chapter, openAt) }.comments
}

/** Keeps the comments fresh while they are in view, and draws the questions and the report form over [content]. */
@Composable
private fun CommentsWithWindows(
    comments: CommentsLoader,
    content: @Composable (ScreenState<CommentsPage>, CommentActing, onReport: (ReportedItem) -> Unit) -> Unit,
) {
    val state by comments.loader.state.collectAsStateWithLifecycle()
    val acting by comments.acting.collectTyped()
    var reported by remember { mutableStateOf<ReportedItem?>(null) }

    RepeatWhileInView(comments, COMMENTS_REFRESH_MILLIS, comments.loader::refreshQuietly)
    val terms = termsCheck("comments", acting.problem == CommentProblem.ReadOnly, acting.isSaving)
    content(state, if (terms.hidesRefusal) acting.copy(problem = null) else acting) { reported = it }
    acting.question?.let { question ->
        PostingWindows(question, interfaceLanguage(), comments::changeText, comments::sendAnyway, comments::finishRules)
    }
    TermsWindow(terms)
    reported?.let { ReportSheet(it, onClose = { reported = null }) }
}

/** The list, or what stands in its place. */
@Composable
private fun CommentsState(
    state: ScreenState<CommentsPage>,
    name: String,
    acting: CommentActing,
    comments: CommentsLoader,
    onReport: (ReportedItem) -> Unit,
) = ListPageState(state, name, comments.loader::tryAgain, { RowsSkeleton() }) { CommentRows(it, acting, comments, onReport) }

/** What became of the last change, at the foot; screen readers read it out. */
@Composable
internal fun CommentNoticeLine(acting: CommentActing, comments: CommentsLoader, modifier: Modifier = Modifier) {
    val notice = acting.notice
    val undo = (notice as? CommentNotice.Deleted)?.let {
        NoticeAction(stringResource(Res.string.appLibrary__undo)) { comments.undo(it) }
    }
    Notice(notice?.let { noticeWords(it, acting.limit) }, comments::noticeShown, modifier, undo, event = notice)
}

@Composable
private fun noticeWords(notice: CommentNotice, limit: Int): String = when (notice) {
    is CommentNotice.Deleted -> stringResource(Res.string.comments__comment__deletedUndo)
    CommentNotice.DownvoteSent -> stringResource(Res.string.comments__downvote__sent)
    is CommentNotice.DownvoteFailed -> stringResource(
        if (notice.isRefused) Res.string.comments__downvote__failures__read_only else Res.string.comments__downvote__failures__other,
    )
    is CommentNotice.ReactionFailed -> stringResource(
        if (notice.isRefused) Res.string.comments__reactions__failures__read_only else Res.string.comments__reactions__failures__other,
    )
    is CommentNotice.ResumeFailed -> stringResource(
        if (notice.isRefused) Res.string.comments__section__resumeNotActive else Res.string.comments__section__resumeFailed,
    )
    CommentNotice.MoreFailed -> stringResource(Res.string.comments__section__loadFailed)
    is CommentNotice.ChangeFailed -> commentProblemWords(notice.problem, limit)
}
