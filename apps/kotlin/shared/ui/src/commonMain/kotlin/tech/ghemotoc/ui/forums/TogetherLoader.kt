/*
 * What Together shows: the threads with news, the threads the member follows, the forums and their spaces, with how much is
 * new in each (S1-E16-24 and S1-E16-39; boards F01 and F01b).
 * Who calls it: TogetherViewModel.
 * What it calls next: ForumRepository and SpaceRepository, side by side.
 */
package tech.ghemotoc.ui.forums

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.spaces.SpaceRepository
import tech.ghemotoc.ui.state.PageLoader

/**
 * The page. A visitor gets only the forums.
 *
 * @property newThreads the threads with unread posts, as the website's "New since the last visit" has them.
 * @property joined the member's spaces, their classes too.
 * @property newCounts how many threads are new in each forum, by its address; a space's too.
 */
data class TogetherContent(
    val followed: List<FollowedThreadAnswer>,
    val forums: List<ForumRow>,
    val joined: List<SpaceAnswer>,
    val newCounts: Map<String, Int>,
    val newThreads: List<NewThreadAnswer> = emptyList(),
) {
    /**
     * "New since the last visit" (S1-E16-110): the website's list, then any followed thread with news
     * that it didn't reach, the latest post first.
     */
    val news: List<NewThreadAnswer>
        get() {
            val listed = newThreads.map { it.number }.toSet()
            val followedToo = followed.filter { it.newCount > 0 && it.number !in listed }
                .map { NewThreadAnswer(it.number, it.title, newCount = it.newCount, lastPostAt = it.lastPostAt) }
            return (newThreads + followedToo).sortedByDescending { it.lastPostAt.orEmpty() }
        }

    /** The other followed threads. */
    val followedWithoutNews: List<FollowedThreadAnswer>
        get() {
            val listed = newThreads.map { it.number }.toSet()
            return followed.filterNot { it.newCount > 0 || it.number in listed }
        }
}

/** How many followed threads the page reads: the most the database sends. */
private const val MOST_FOLLOWED = 50

/** How many threads with news the page reads: the most the database sends. */
private const val MOST_NEW = 20

/**
 * Reads the parts at once. Without the forums there is no page; the threads with news, the followed
 * threads, the spaces and the counts are only left out when they don't come, and the next visit asks again.
 */
suspend fun readTogether(forums: ForumRepository, spaces: SpaceRepository, isMember: Boolean): DataResult<TogetherContent> =
    coroutineScope {
        val followed = async { if (isMember) forums.followed(MOST_FOLLOWED) else null }
        val newCounts = async { if (isMember) forums.newCounts() else emptyMap() }
        val joined = async { if (isMember) spaces.joined() else null }
        val newThreads = async { if (isMember) forums.newForYou(MOST_NEW) else null }
        forums.forums(newCounts.await()).map { rows ->
            TogetherContent(
                followed = (followed.await() as? DataResult.Success)?.value.orEmpty(),
                // A category only groups forums, so it isn't a row.
                forums = rows.filterNot { it.isCategory },
                joined = (joined.await() as? DataResult.Success)?.value.orEmpty(),
                newCounts = newCounts.await(),
                newThreads = (newThreads.await() as? DataResult.Success)?.value.orEmpty(),
            )
        }
    }

/** Keeps the page while a forum is open on top or the phone turns. */
class TogetherViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    /** The page's loading rules and state. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { isMember ->
        readTogether(ForumRepository(backend.calls, language), SpaceRepository(backend.calls), isMember)
    }
}
