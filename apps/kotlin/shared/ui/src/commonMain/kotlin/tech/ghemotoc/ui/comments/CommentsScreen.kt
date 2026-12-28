/*
 * A chapter's comments (S1-E16-36; board X13).
 * Who calls it: RouteScreen, for the route ChapterComments: the chip at a chapter's end, and links
 * to a comment. It takes the whole phone, like a thread.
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
import tech.ghemotoc.ui.story.interfaceLanguage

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
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val key = "comments-${chapter.storySlug}-${chapter.chapterCode}-$openAt-$language"
    val comments = viewModel(key = key) { CommentsViewModel(backend, language, chapter, openAt) }.comments
    val state by comments.loader.state.collectAsStateWithLifecycle()
    val acting by comments.acting.collectAsStateWithLifecycle()
    var reported by remember { mutableStateOf<ReportedItem?>(null) }

    RepeatWhileInView(comments, COMMENTS_REFRESH_MILLIS, comments.loader::refreshQuietly)

    val page = (state as? ScreenState.Ready)?.value
    val name = stringResource(Res.string.comments__section__eyebrow)
    Box(modifier) {
        ListPage(
            Modifier.imePadding(),
            bar = { ScreenTopBar(name) },
            foot = page?.let { { CommentFoot(it, acting, comments) } },
        ) {
            ListPageState(state, name, comments.loader::tryAgain, { RowsSkeleton() }) {
                CommentRows(it, acting, comments, onReport = { item -> reported = item })
            }
        }
        CommentNoticeLine(acting, comments, Modifier.align(Alignment.BottomCenter))
    }
    acting.question?.let { question ->
        PostingWindows(question, language, comments::changeText, comments::sendAnyway, comments::finishRules)
    }
    reported?.let { ReportSheet(it, onClose = { reported = null }) }
}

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
