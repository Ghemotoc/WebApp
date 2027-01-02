/*
 * One thread (S1-E16-24; boards F05 to F05f).
 * Who calls it: RouteScreen, for the route Thread. It takes the whole phone, like a chat.
 * What it calls next: ThreadPosts for the posts, ReplyFoot for the field, ThreadWindows for the
 * questions, ReportSheet.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.imePadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.LocalWindowsStart
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__firstNewPost
import tech.ghemotoc.ui.resources.appForums__reportThread
import tech.ghemotoc.ui.resources.common__nav__together
import tech.ghemotoc.ui.resources.forums__answer__failures__gone
import tech.ghemotoc.ui.resources.forums__answer__failures__not_reply
import tech.ghemotoc.ui.resources.forums__answer__failures__not_starter
import tech.ghemotoc.ui.resources.forums__answer__failures__unreachable
import tech.ghemotoc.ui.resources.forums__post__linkCopied
import tech.ghemotoc.ui.resources.forums__thread__follow__failed
import tech.ghemotoc.ui.resources.forums__thread__follow__follow
import tech.ghemotoc.ui.resources.forums__thread__follow__following
import tech.ghemotoc.ui.resources.forums__thread__loadFailed
import tech.ghemotoc.ui.resources.forums__thread__notFound
import tech.ghemotoc.ui.resources.forums__thread__reportLabel
import tech.ghemotoc.ui.resources.forums__votes__failed
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.state.RepeatWhileInView
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.terms.TermsWindow
import tech.ghemotoc.ui.terms.termsCheck

/** How often the thread is asked for while it is in view. */
private const val THREAD_REFRESH_MILLIS = 60_000L

/** What stands over the thread. @property post the post it is about, or null for the thread. */
internal sealed interface ThreadWindow {
    /** Changing the member's own post. @property title the thread's, which changes with its first post; else null. */
    data class Edit(val post: PostAnswer, val title: String?) : ThreadWindow

    /** "Delete this post?" */
    data class Delete(val post: PostAnswer) : ThreadWindow

    /** A report about a post or the thread. */
    data class Report(val item: ReportedItem) : ThreadWindow
}

/**
 * The page.
 *
 * @param number the thread's number.
 * @param openAt the post to open at, or null for the first new one.
 * @param modifier size and padding from the frame.
 */
@Composable
fun ThreadScreen(number: Long, openAt: Int?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    val thread = viewModel(key = "thread-$number-$openAt-$language") { ThreadViewModel(backend, language, number, openAt) }.thread
    val state by thread.loader.state.collectAsStateWithLifecycle()
    val acting by thread.acting.collectTyped()
    var window by remember { mutableStateOf<ThreadWindow?>(null) }

    RepeatWhileInView(thread, THREAD_REFRESH_MILLIS, thread.loader::refreshQuietly)
    // The member deleted the first post, and with it the thread.
    LaunchedEffect(acting.isGone) { if (acting.isGone) navigator.back() }
    // A post was changed or deleted, so the window that asked for it is done.
    LaunchedEffect(acting.changed) { if (acting.changed > 0) window = null }

    val page = (state as? ScreenState.Ready)?.value
    // A window over the page says itself why its text wasn't sent.
    val terms = termsCheck("thread", window == null && acting.problem?.refusal == ForumRefusal.NotActive, acting.isSaving)
    val shown = if (window != null || terms.hidesRefusal) acting.copy(problem = null) else acting
    Box(modifier) {
        ListPage(
            Modifier.imePadding(),
            bar = { ScreenTopBar(page?.let { barTitle(it.thread) }) { if (page != null) ThreadMenu(page, thread) { window = it } } },
            foot = page?.takeIf { it.hasFoot }?.let { { ReplyFoot(it, shown, thread) } },
        ) {
            if (state == ScreenState.Problem(DataProblem.NotFound)) {
                StartPage { StartMessage(stringResource(Res.string.forums__thread__notFound), isWholePage = true) }
            } else {
                val name = stringResource(Res.string.common__nav__together)
                ListPageState(state, name, thread.loader::tryAgain, { RowsSkeleton() }) {
                    ThreadPosts(it, shown, thread) { open -> window = open }
                }
            }
        }
        val words = acting.notice?.let { stringResource(noticeWords(it)) }
        Notice(words, thread::noticeShown, Modifier.align(Alignment.BottomCenter), event = acting.notice)
    }
    TermsWindow(terms)
    ThreadWindows(window, acting, thread, onClose = {
        thread.forgetProblem()
        window = null
    })
}

/**
 * A space's name, or the page's own: the forum's name is on the page before. Beside its list on a
 * half-open phone it is the thread's title, because the list's bar already says where it is.
 */
@Composable
private fun barTitle(thread: ThreadHeader): String {
    val standsBesideItsList = LocalWindowsStart.current != null
    return if (standsBesideItsList) thread.title else thread.space?.name ?: stringResource(Res.string.common__nav__together)
}

private fun noticeWords(notice: ThreadNotice): StringResource = when (notice) {
    ThreadNotice.VoteFailed -> Res.string.forums__votes__failed
    ThreadNotice.FollowFailed -> Res.string.forums__thread__follow__failed
    ThreadNotice.MoreFailed -> Res.string.forums__thread__loadFailed
    ThreadNotice.LinkCopied -> Res.string.forums__post__linkCopied
    ThreadNotice.AnswerNotStarter -> Res.string.forums__answer__failures__not_starter
    ThreadNotice.AnswerNotReply -> Res.string.forums__answer__failures__not_reply
    ThreadNotice.AnswerGone -> Res.string.forums__answer__failures__gone
    ThreadNotice.AnswerFailed -> Res.string.forums__answer__failures__unreachable
}

/** Follow thread, Go to first new post, Share and Report thread (board F05b). */
@Composable
private fun ThreadMenu(page: ThreadPage, loader: ThreadLoader, open: (ThreadWindow) -> Unit) {
    val share = rememberShareText()
    val thread = page.thread
    val reported = ReportedItem(
        ReportableType.FORUM_THREAD,
        thread.id,
        stringResource(Res.string.forums__thread__reportLabel, thread.title),
    )
    BarMenu { close ->
        if (page.isMember) {
            val words = if (thread.isFollowing) Res.string.forums__thread__follow__following else Res.string.forums__thread__follow__follow
            MenuLine(stringResource(words), close, isPicked = thread.isFollowing, onPick = loader::toggleFollow)
        }
        if (page.firstNew != null) MenuLine(stringResource(Res.string.appForums__firstNewPost), close, onPick = loader::goToFirstNew)
        MenuLine(stringResource(Res.string.sharing__button__button), close) { share(threadAddress(thread)) }
        if (!thread.isMine) MenuLine(stringResource(Res.string.appForums__reportThread), close) { open(ThreadWindow.Report(reported)) }
    }
}

/** The thread's address on the website. @param post the post to open at, or null. */
internal fun threadAddress(thread: ThreadHeader, post: Int? = null): String {
    val page = "${GhemotocBrand.siteUrl}/forums/${thread.forumSlug}/${thread.number}"
    return if (post == null) page else "$page?post=$post"
}
