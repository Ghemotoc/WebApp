/*
 * One forum: its name, its subforums and its threads (S1-E16-24; boards F03 to F03d).
 * Who calls it: ForumViewModel.
 * What it calls next: ForumRepository, through PageLoader for the forum and PagedLoader for the
 * threads.
 */
package tech.ghemotoc.ui.forums

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.PagedLoader

/** A forum's page. @property inside the forums in it. */
data class ForumPage(val forum: ForumRow, val inside: List<ForumRow>)

/** The page of [slug] among all [forums], or null when there is no such forum. */
fun forumPage(forums: List<ForumRow>, slug: String): ForumPage? {
    val forum = forums.firstOrNull { it.slug == slug } ?: return null
    return ForumPage(forum, forums.filter { it.parentSlug == slug })
}

/**
 * The threads of one forum or space, a page at a time.
 *
 * @param slug the forum's address; a space's is "space-" and its own.
 */
class ThreadListLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val forums: ForumRepository,
    private val slug: String,
) {
    /** The pinned threads come only with the first page and aren't counted by the database's skip. */
    private var pinnedCount = 0

    /** The list and its order. */
    val threads = PagedLoader<ThreadOrder, ThreadRowAnswer>(
        scope,
        signInState,
        first = ThreadOrder.Latest,
        idOf = { it.number.toString() },
    ) { order, _, offset ->
        val answer = forums.threads(slug, order, skip = maxOf(0, offset - pinnedCount))
        if (offset == 0 && answer is DataResult.Success) pinnedCount = answer.value.threads.count { it.isPinned }
        answer.map { Listed(it.total, it.threads) }
    }

    /** The member opened a thread, so it isn't new any more when they come back. */
    fun opened(number: Long) = threads.change { if (it.number == number) it.copy(isUnread = false) else it }

    /** Marks each thread as read. @param onFailed the database didn't take it. */
    fun markAllRead(onFailed: () -> Unit) {
        scope.launch {
            when (forums.markForumRead(slug)) {
                is DataResult.Success -> threads.change { it.copy(isUnread = false) }
                is DataResult.Failure -> onFailed()
            }
        }
    }
}

/** Keeps a forum while a thread is open on top or the phone turns. */
class ForumViewModel(backend: GhemotocBackend, language: String, slug: String) : ViewModel() {
    private val forums = ForumRepository(backend.calls, language)

    /** The forum's name, description and subforums. */
    val page = PageLoader(viewModelScope, backend.session.signInState) { isMember ->
        val newCounts = if (isMember) forums.newCounts() else emptyMap()
        forums.forums(newCounts).map { forumPage(it, slug) }.orNotFound()
    }

    /** Its threads. */
    val list = ThreadListLoader(viewModelScope, backend.session.signInState, forums, slug)
}
