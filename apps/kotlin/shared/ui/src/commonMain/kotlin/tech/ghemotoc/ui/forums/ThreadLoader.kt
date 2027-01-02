/*
 * One thread: loading its posts, replying, voting and following (S1-E16-24; boards F05 to F05f).
 * Who calls it: ThreadViewModel, one per screen, so leaving the screen stops the calls.
 * What it calls next: PageLoader for loading, ForumRepository for the calls, SpaceRepository for why
 * a reader can't reply in a space.
 */
package tech.ghemotoc.ui.forums

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.spaces.SpaceEntry
import tech.ghemotoc.ui.spaces.SpaceRepository
import tech.ghemotoc.ui.spaces.spaceEntry
import tech.ghemotoc.ui.state.PageLoader

/** The post a reply answers. @property words its first words, for the line above the field. */
data class QuotedPost(val id: String, val name: String, val words: String)

/** What a line at the foot of the thread can say. */
enum class ThreadNotice {
    VoteFailed, FollowFailed, MoreFailed, LinkCopied,

    // Why "This answered it" did not work, as the website words it.
    AnswerNotStarter, AnswerNotReply, AnswerGone, AnswerFailed,
}

/** Why a member can't reply though the thread is open. */
enum class ReplyStop { NotActive, JoinSpace, Waiting, OtherAgeGroup, SpaceLocked }

/**
 * A thread on screen.
 *
 * @property firstNew the first post the member hadn't read when they opened it, or null.
 * @property isMember someone is signed in.
 * @property stop why they can't reply, or null when they can or the thread itself says it.
 */
data class ThreadPage(
    val answer: ThreadAnswer,
    val firstNew: Int?,
    val isMember: Boolean,
    val stop: ReplyStop? = null,
) {
    /** The facts of the thread. */
    val thread: ThreadHeader get() = answer.thread

    /** The title, when [post] is the first one: its writer can change both at once. Null for a reply. */
    fun titleWith(post: PostAnswer): String? = thread.title.takeIf { post.number == 1 }
}

/**
 * What the member is doing in the thread.
 *
 * @property goTo the post to scroll to, or null.
 * @property changed how many posts were changed or deleted here, so that an open window closes.
 * @property isGone the member deleted the first post and with it the thread, so the page closes.
 */
data class ThreadActing(
    val text: String = "",
    val quote: QuotedPost? = null,
    val isSaving: Boolean = false,
    val problem: ForumProblem? = null,
    val notice: ThreadNotice? = null,
    val goTo: Int? = null,
    val changed: Int = 0,
    val isGone: Boolean = false,
)

/** What deleting a post did. */
@Serializable
data class DeletedPost(@SerialName("thread_deleted") val threadDeleted: Boolean = false)

/** How many posts are read after the first new one, so that it doesn't stand at the very foot. */
private const val POSTS_AFTER_THE_NEW = 5

/** The words of a quoted post that the line above the field shows. */
private const val QUOTE_WORDS = 80

/** One thread. @param number its number. @param openAt the post its link names, or null. */
class ThreadLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val forums: ForumRepository,
    private val spaces: SpaceRepository,
    private val number: Long,
    openAt: Int?,
) {
    private val currentActing = MutableStateFlow(ThreadActing(goTo = openAt))
    private var wanted = openAt ?: 0
    private var firstNew: Int? = null
    private var isOpened = false
    private var readUpTo = 0

    /** The last post on screen, so a page read again keeps the posts the reader had. */
    private var lastShown = 0

    /** The reply field and what became of the last change. */
    val acting: StateFlow<ThreadActing> = currentActing.asStateFlow()

    /** The thread's loading rules and state. Last, because it starts reading at once and the read uses the rest. */
    val loader = PageLoader(scope, signInState, ::readThread)

    // ---- Reading ----

    /** The posts on screen again, or the first ones with those up to the first new one. */
    private suspend fun readThread(isMember: Boolean): DataResult<ThreadPage> {
        val first = forums.thread(number, upTo = maxOf(lastShown, wanted).takeIf { it > 0 })
        if (first !is DataResult.Success) return first as DataResult.Failure
        val answer = openedAtTheNew(first.value) ?: return DataResult.Failure(DataProblem.Unknown)
        lastShown = answer.posts.lastOrNull()?.number ?: 0
        if (isMember) markRead(answer)
        return DataResult.Success(ThreadPage(answer, firstNew, isMember, stopFor(answer.thread, isMember)))
    }

    /** The first time, a thread opens at the first post the member hasn't read (board F01). */
    private suspend fun openedAtTheNew(answer: ThreadAnswer): ThreadAnswer? {
        if (isOpened) return answer
        isOpened = true
        scope.launch { forums.recordView(number) }
        // Everything is new in a thread never opened before; that one starts at its top.
        val new = answer.thread.firstUnreadPost?.takeIf { it > 1 } ?: return answer
        firstNew = new
        if (currentActing.value.goTo == null) act { it.copy(goTo = new) }
        val isLoaded = !answer.hasMore || answer.posts.any { it.number >= new }
        if (isLoaded) return answer
        return (forums.thread(number, upTo = new + POSTS_AFTER_THE_NEW) as? DataResult.Success)?.value
    }

    /** Tells the database how far the member has read. */
    private fun markRead(answer: ThreadAnswer) {
        val last = answer.posts.lastOrNull()?.number ?: return
        if (last <= readUpTo) return
        readUpTo = last
        scope.launch { forums.markRead(number, last) }
    }

    /** Why a member can't reply. Only the space itself knows whether they may join. */
    private suspend fun stopFor(thread: ThreadHeader, isMember: Boolean): ReplyStop? {
        if (!isMember || thread.canReply || thread.lock != null) return null
        val space = thread.space ?: return ReplyStop.NotActive
        val page = (spaces.space(space.slug) as? DataResult.Success)?.value ?: return ReplyStop.JoinSpace
        return when (spaceEntry(page, isMember = true)) {
            SpaceEntry.Join -> ReplyStop.JoinSpace
            SpaceEntry.Waiting -> ReplyStop.Waiting
            SpaceEntry.OtherAgeGroup -> ReplyStop.OtherAgeGroup
            else -> if (page.isLocked) ReplyStop.SpaceLocked else ReplyStop.NotActive
        }
    }

    /** The reader wants the next posts. */
    fun showMore() = save {
        val shown = loader.page?.answer ?: return@save
        val last = shown.posts.lastOrNull()?.number ?: return@save
        when (val next = forums.thread(number, after = last)) {
            is DataResult.Failure -> act { it.copy(notice = ThreadNotice.MoreFailed) }
            is DataResult.Success -> {
                val all = next.value.copy(posts = shown.posts + next.value.posts)
                loader.change { it.copy(answer = all) }
                lastShown = all.posts.lastOrNull()?.number ?: last
                // A visitor never gets here: their answer has no more posts.
                markRead(all)
            }
        }
    }

    /** Goes to the first new post. */
    fun goToFirstNew() = act { it.copy(goTo = firstNew) }

    /** The page stands where it should. */
    fun arrived() = act { it.copy(goTo = null) }

    // ---- Replying ----

    /** The member typed. */
    fun type(text: String) = act { it.copy(text = text, problem = null) }

    /** The reply answers [post], or nobody in particular. */
    fun quote(post: PostAnswer?, name: String = "") {
        val quoted = post?.let { QuotedPost(it.id, name, plainWords(it.body.orEmpty()).take(QUOTE_WORDS)) }
        act { it.copy(quote = quoted, problem = null) }
    }

    /** Sends what is typed. It stays in the field until it has gone. */
    fun send() {
        val typed = currentActing.value
        if (typed.text.isBlank()) return act { it.copy(problem = ForumProblem(ForumRefusal.BodyEmpty)) }
        save {
            when (val sent = forums.reply(number, typed.text.trim(), typed.quote?.id)) {
                is DataResult.Failure -> act { it.copy(problem = forumProblemFor(sent)) }
                is DataResult.Success -> {
                    act { it.copy(text = "", quote = null, problem = null, goTo = sent.value.number) }
                    wanted = sent.value.number
                    readAgain()
                }
            }
        }
    }

    // ---- The member's own posts ----

    /** Saves the new words of the member's own post. @param title the thread's new title, or null to leave it. */
    fun edit(post: PostAnswer, text: String, title: String? = null) {
        val missing = when {
            title?.isBlank() == true -> ForumRefusal.TitleEmpty
            text.isBlank() -> ForumRefusal.BodyEmpty
            else -> null
        }
        if (missing != null) return act { it.copy(problem = ForumProblem(missing)) }
        save { changed(forums.editPost(post.id, text.trim(), title?.trim())) }
    }

    /** Deletes the member's own post. The first post takes the thread with it while nobody replied. */
    fun delete(post: PostAnswer) = save {
        val answer = forums.deletePost(post.id)
        val isGone = (answer as? DataResult.Success)?.value?.threadDeleted == true
        if (isGone) act { it.copy(isGone = true) } else changed(answer)
    }

    /** Reads the thread again after a change, or says why it was refused. */
    private fun changed(answer: DataResult<*>) {
        if (answer is DataResult.Failure) return act { it.copy(problem = forumProblemFor(answer)) }
        act { it.copy(problem = null, changed = it.changed + 1) }
        readAgain()
    }

    /** The window with a problem was closed. */
    fun forgetProblem() = act { it.copy(problem = null) }

    // ---- Votes and following ----

    /** Votes [vote] ("up" or "down"), or takes that vote back. */
    fun vote(post: PostAnswer, vote: String) = save {
        val wantedVote = vote.takeUnless { post.votes?.mine == vote }
        when (val saved = forums.vote(post.id, wantedVote)) {
            is DataResult.Failure -> act { it.copy(notice = ThreadNotice.VoteFailed) }
            is DataResult.Success -> changePost(post.id) { it.withVote(saved.value) }
        }
    }

    /** Marks [post] as the reply that answered the thread, or takes the mark away from it. */
    fun toggleAnswer(post: PostAnswer) = save {
        val saved = forums.markAnswer(number, post.number.takeUnless { post.isAnswer })
        // The mark may move from another reply, so the posts are read again rather than changed here.
        if (saved is DataResult.Failure) act { it.copy(notice = answerNoticeFor(saved)) } else readAgain()
    }

    /** Follows the thread, or stops. */
    fun toggleFollow() = save {
        val thread = loader.page?.thread ?: return@save
        when (val saved = forums.follow(number, !thread.isFollowing)) {
            is DataResult.Failure -> act { it.copy(notice = ThreadNotice.FollowFailed) }
            is DataResult.Success -> loader.change { page ->
                page.copy(answer = page.answer.copy(thread = page.thread.copy(isFollowing = saved.value)))
            }
        }
    }

    // ---- Lines at the foot ----

    /** The address of a post went to the clipboard. */
    fun linkCopied() = act { it.copy(notice = ThreadNotice.LinkCopied) }

    /** The line has been read. */
    fun noticeShown() = act { it.copy(notice = null) }

    // ---- Shared ----

    private fun changePost(id: String, edit: (PostAnswer) -> PostAnswer) = loader.change { page ->
        page.copy(answer = page.answer.copy(posts = page.answer.posts.map { if (it.id == id) edit(it) else it }))
    }

    /** A read that began before the change would bring the thread as it was, so it is dropped first. */
    private fun readAgain() {
        loader.change { it }
        loader.refreshQuietly()
    }

    private fun act(change: (ThreadActing) -> ThreadActing) {
        currentActing.value = change(currentActing.value)
    }

    /** Runs one change at a time, so a double tap replies once. */
    private fun save(change: suspend () -> Unit) {
        if (currentActing.value.isSaving) return
        act { it.copy(isSaving = true) }
        scope.launch {
            change()
            act { it.copy(isSaving = false) }
        }
    }
}

/** What a refused "This answered it" means. The hints are mark_forum_thread_answer()'s. */
private fun answerNoticeFor(failure: DataResult.Failure): ThreadNotice = when (failure.hint) {
    "answer:not_starter" -> ThreadNotice.AnswerNotStarter
    "answer:not_reply" -> ThreadNotice.AnswerNotReply
    "thread:missing" -> ThreadNotice.AnswerGone
    else -> ThreadNotice.AnswerFailed
}

/** The post after the member's vote became [vote]. */
fun PostAnswer.withVote(vote: String?): PostAnswer {
    val before = votes ?: return this
    val change = (if (vote == VOTE_UP) 1 else 0) - (if (before.mine == VOTE_UP) 1 else 0)
    return copy(votes = before.copy(up = maxOf(0, before.up + change), mine = vote))
}

internal const val VOTE_UP = "up"
internal const val VOTE_DOWN = "down"

/** Keeps a thread and what is typed in it while the phone turns. */
class ThreadViewModel(backend: GhemotocBackend, language: String, number: Long, openAt: Int?) : ViewModel() {
    /** The thread. */
    val thread = ThreadLoader(
        viewModelScope,
        backend.session.signInState,
        ForumRepository(backend.calls, language),
        SpaceRepository(backend.calls),
        number,
        openAt,
    )
}
