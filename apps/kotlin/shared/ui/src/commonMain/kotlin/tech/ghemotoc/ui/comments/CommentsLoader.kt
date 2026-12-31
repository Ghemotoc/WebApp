/*
 * A chapter's comments: reading them, posting, replying, reacting, downvoting, deleting and taking
 * a deletion back (S1-E16-36; the website's src/features/comments/hooks/).
 * Who calls it: CommentsViewModel, one per screen, so leaving the screen stops the calls.
 * What it calls next: PageLoader for loading, CommentRepository for the calls, BeforePosting for
 * the questions before a comment goes out.
 */
package tech.ghemotoc.ui.comments

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.ReactionKind
import tech.ghemotoc.data.CommentLimits
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.posting.AccountPostingChecks
import tech.ghemotoc.ui.posting.BeforePosting
import tech.ghemotoc.ui.posting.PostingQuestion
import tech.ghemotoc.ui.state.PageLoader

/** How many pages are read to find the comment a link names, as on the website. */
private const val MOST_PAGES_FOR_A_LINK = 10

/** The outcome of "Resume now" when it worked, and when the account can't change stories. */
private const val RESUMED = "ok"
private const val NOT_ACTIVE = "not_active"

/** The comments on screen. @property isMember someone is signed in. */
data class CommentsPage(val answer: CommentsAnswer, val isMember: Boolean, val order: CommentOrder)

/** What a line at the foot can say. */
sealed interface CommentNotice {
    /** The comment is gone, and Undo brings it back. */
    data class Deleted(val commentId: String) : CommentNotice

    /** Only moderators see the downvote. */
    data object DownvoteSent : CommentNotice

    /** A downvote that wasn't saved. @property isRefused the account can't downvote yet. */
    data class DownvoteFailed(val isRefused: Boolean) : CommentNotice

    /** A reaction that wasn't saved. @property isRefused the account can't react yet. */
    data class ReactionFailed(val isRefused: Boolean) : CommentNotice

    /** The pause still runs. @property isRefused the account can't change stories now. */
    data class ResumeFailed(val isRefused: Boolean) : CommentNotice

    /** The next comments didn't come. */
    data object MoreFailed : CommentNotice

    /** Deleting or bringing back was refused. */
    data class ChangeFailed(val problem: CommentProblem) : CommentNotice
}

/**
 * What the reader is doing among the comments.
 *
 * @property text what is typed; it stays until it has gone out.
 * @property replyTo the comment the text answers, or null.
 * @property words the words of the paragraph the note is on, or null for the whole of it.
 * @property isNote the text goes on a paragraph, where comments are shorter.
 * @property question what is asked before the text goes out, or null.
 * @property goTo the comment to scroll to, or null.
 */
data class CommentActing(
    val text: String = "",
    val isSpoiler: Boolean = false,
    val replyTo: CommentAnswer? = null,
    val words: ChosenWords? = null,
    val isNote: Boolean = false,
    val limits: CommentLimits = CommentLimits(),
    val isSaving: Boolean = false,
    val problem: CommentProblem? = null,
    val question: PostingQuestion? = null,
    val notice: CommentNotice? = null,
    val goTo: String? = null,
) {
    /** The most characters the text may have: an answer on a paragraph is as short as the comments there. */
    val limit: Int get() = if (isNote || replyTo?.place != null) limits.paragraph else limits.chapter
}

/** The comments of [chapter]. @param openAt the comment a link names, or null. */
class CommentsLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val comments: CommentRepository,
    private val before: BeforePosting,
    private val readLimits: suspend () -> CommentLimits,
    private val chapter: CommentedChapter,
    openAt: String? = null,
) {
    private val currentActing = MutableStateFlow(CommentActing(goTo = openAt, isNote = chapter.place != null))
    private var order = CommentOrder.Newest

    /** The comment to look for beyond the first page, or null once it was looked for. */
    private var wanted = openAt

    /** How many comments were on screen, so a page read again keeps them. */
    private var shown = 0

    /** The field and what became of the last change. */
    val acting: StateFlow<CommentActing> = currentActing.asStateFlow()

    /** The loading rules and state. Last, because it starts reading at once and the read uses the rest. */
    val loader = PageLoader(scope, signInState, ::read)

    init {
        scope.launch {
            val limits = readLimits()
            act { it.copy(limits = limits) }
        }
    }

    // ---- Reading ----

    /** The first page, and those after it as far as the reader was or a link leads. */
    private suspend fun read(isMember: Boolean): DataResult<CommentsPage> {
        val first = comments.page(chapter, order)
        if (first !is DataResult.Success) return first.map { CommentsPage(it, isMember, order) }
        var answer = first.value
        var pages = 1
        while (answer.hasMore && isLookingFurther(answer, pages)) {
            val next = nextPage(answer) ?: break
            answer = next
            pages += 1
        }
        wanted = null
        shown = answer.comments.size
        return DataResult.Success(CommentsPage(answer, isMember, order))
    }

    /** True while comments the reader had on screen, or the one a link names, are still missing. */
    private fun isLookingFurther(answer: CommentsAnswer, pages: Int): Boolean {
        val linked = wanted
        val isMissing = linked != null && answer.find(linked) == null && pages < MOST_PAGES_FOR_A_LINK
        return isMissing || answer.comments.size < shown
    }

    /** [answer] with the page after it, or null when it couldn't be read. */
    private suspend fun nextPage(answer: CommentsAnswer): CommentsAnswer? {
        val last = answer.comments.lastOrNull() ?: return null
        val next = (comments.page(chapter, order, after = last) as? DataResult.Success)?.value ?: return null
        // A comment that stands on both pages is shown once.
        val known = answer.comments.map { it.id }.toSet()
        return next.copy(comments = answer.comments + next.comments.filterNot { it.id in known })
    }

    /** The reader wants the next comments. */
    fun showMore() = save {
        val page = loader.page ?: return@save
        val longer = nextPage(page.answer) ?: return@save act { it.copy(notice = CommentNotice.MoreFailed) }
        shown = longer.comments.size
        loader.change { it.copy(answer = longer) }
    }

    /** Puts the comments in another order. */
    fun sort(wantedOrder: CommentOrder) {
        if (wantedOrder == order) return
        order = wantedOrder
        shown = 0
        loader.tryAgain()
    }

    /** The page stands where it should. */
    fun arrived() = act { it.copy(goTo = null) }

    // ---- Writing ----

    /** The member typed. */
    fun type(text: String) = act { it.copy(text = text, problem = null) }

    /** The comment gives something away, or doesn't. */
    fun markSpoiler(isSpoiler: Boolean) = act { it.copy(isSpoiler = isSpoiler) }

    /** The text answers [comment], or nobody in particular. */
    fun replyTo(comment: CommentAnswer?) = act { it.copy(replyTo = comment, problem = null) }

    /** The note is on these [words], or on the whole paragraph. */
    fun choose(words: ChosenWords?) = act { it.copy(words = words, problem = null) }

    /** Sends what is typed, unless there is something to ask first. */
    fun send() {
        val text = currentActing.value.text.trim()
        if (text.isEmpty()) return act { it.copy(problem = CommentProblem.Empty) }
        save {
            val question = before.questionFor(text)
            if (question == null) post(text) else act { it.copy(question = question) }
        }
    }

    /** The member goes back to the text. */
    fun changeText() = act { it.copy(question = null) }

    /** The member sends the text as it is; the next question may still come. */
    fun sendAnyway() {
        val question = currentActing.value.question ?: return
        before.accept(question, currentActing.value.text.trim())
        act { it.copy(question = null) }
        send()
    }

    /** The rules were read or skipped. The text waits in the field for Send. */
    fun finishRules() {
        act { it.copy(question = null) }
        scope.launch { before.finishRules() }
    }

    /** Posts [text]; it leaves the field once the database has it. */
    private suspend fun post(text: String) {
        val typed = currentActing.value
        when (val sent = comments.post(chapter, NewComment(text, typed.isSpoiler, typed.replyTo?.id, typed.words))) {
            is DataResult.Failure -> act { it.copy(problem = commentProblemFor(sent)) }
            is DataResult.Success -> {
                act { it.copy(text = "", isSpoiler = false, replyTo = null, words = null, problem = null, goTo = sent.value.id) }
                wanted = sent.value.id
                readAgain()
            }
        }
    }

    // ---- What can be done with a comment ----

    /** Deletes [comment]; a line offers to bring it back. */
    fun delete(comment: CommentAnswer) = save { changed(comments.delete(comment.id), CommentNotice.Deleted(comment.id)) }

    /** Brings back the comment that was deleted. */
    fun undo(deleted: CommentNotice.Deleted) = save {
        act { it.copy(notice = null) }
        changed(comments.restore(deleted.commentId), notice = null)
    }

    /** Reads the comments again after a change, or says why it was refused. */
    private fun changed(answer: DataResult<Boolean>, notice: CommentNotice?) {
        if (answer is DataResult.Failure) return act { it.copy(notice = CommentNotice.ChangeFailed(commentProblemFor(answer))) }
        act { it.copy(notice = notice) }
        readAgain()
    }

    /** Reacts with [kind], or takes that reaction back. */
    fun react(comment: CommentAnswer, kind: ReactionKind) = save {
        when (val saved = comments.react(comment.id, kind.takeUnless { comment.reactions.mine == kind })) {
            is DataResult.Failure -> act { it.copy(notice = CommentNotice.ReactionFailed(saved.isRefusal)) }
            is DataResult.Success -> change(comment.id) { it.copy(reactions = saved.value) }
        }
    }

    /** Downvotes [comment], or takes that back. */
    fun toggleDownvote(comment: CommentAnswer) = save {
        val isWanted = !comment.isDownvotedByMe
        when (val saved = comments.downvote(comment.id, isWanted)) {
            is DataResult.Failure -> act { it.copy(notice = CommentNotice.DownvoteFailed(saved.isRefusal)) }
            is DataResult.Success -> {
                change(comment.id) { it.copy(isDownvotedByMe = isWanted) }
                if (isWanted) act { it.copy(notice = CommentNotice.DownvoteSent) }
            }
        }
    }

    /** The writer opens new comments again. */
    fun resume() = save {
        val outcome = (comments.resume(chapter.storySlug) as? DataResult.Success)?.value?.outcome
        if (outcome == RESUMED) readAgain() else act { it.copy(notice = CommentNotice.ResumeFailed(outcome == NOT_ACTIVE)) }
    }

    /** The line has been read. */
    fun noticeShown() = act { it.copy(notice = null) }

    // ---- Shared ----

    private val DataResult.Failure.isRefusal: Boolean get() = problem == DataProblem.NotAllowed

    private fun change(id: String, edit: (CommentAnswer) -> CommentAnswer) =
        loader.change { it.copy(answer = it.answer.changing(id, edit)) }

    /** A read that began before the change would bring the comments as they were, so it is dropped first. */
    private fun readAgain() {
        loader.change { it }
        loader.refreshQuietly()
    }

    private fun act(change: (CommentActing) -> CommentActing) {
        currentActing.value = change(currentActing.value)
    }

    /** Runs one change at a time, so a double tap posts once. */
    private fun save(change: suspend () -> Unit) {
        if (currentActing.value.isSaving) return
        act { it.copy(isSaving = true) }
        scope.launch {
            change()
            act { it.copy(isSaving = false) }
        }
    }
}

/** Keeps the comments and what is typed among them while the phone turns. */
class CommentsViewModel(backend: GhemotocBackend, language: String, chapter: CommentedChapter, openAt: String?) : ViewModel() {
    /** The comments. */
    val comments = CommentsLoader(
        viewModelScope,
        backend.session.signInState,
        CommentRepository(backend.calls),
        BeforePosting(AccountPostingChecks(backend, language)),
        backend.postingRules::commentLimits,
        chapter,
        openAt,
    )
}
