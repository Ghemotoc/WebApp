/*
 * A list of stories that grows as the reader scrolls (APPS-LIB-1).
 * Who calls it: ShelfModel and LibraryListModel hold one; StoryGrid and the list pages draw it.
 * What it calls next: LibraryRepository.stories() for the next ones.
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryListAnswer

/**
 * The stories read so far.
 *
 * @property total how many the whole list has.
 * @property isLoadingMore true while the next ones are on their way.
 * @property hasMoreFailed true when the next ones didn't come; the reader tries again.
 */
data class StoryPile(
    val stories: List<StoryCardAnswer>,
    val total: Int,
    val isLoadingMore: Boolean = false,
    val hasMoreFailed: Boolean = false,
) {
    /** True while the list goes on past what is shown. */
    val hasMore: Boolean get() = stories.size < total

    /** The pile without one story. */
    fun without(storySlug: String): StoryPile {
        val left = stories.filterNot { it.slug == storySlug }
        return copy(stories = left, total = total - (stories.size - left.size))
    }

    /** The pile with the next stories under the ones it has. */
    internal fun with(next: StoryListAnswer): StoryPile {
        // A story whose order changed meanwhile may come twice; it keeps its first place.
        val together = (stories + next.stories).distinctBy { it.id }
        // Nothing new means the end, whatever the total says, so the page never asks for ever.
        val total = if (together.size == stories.size) stories.size else next.total
        return StoryPile(together, total)
    }
}

/** The first stories of a list. */
internal fun StoryListAnswer.toPile() = StoryPile(stories, total)

/**
 * Brings the next stories of one list.
 *
 * @param read asks the database, given how many are shown already.
 * @param pile the pile on screen, or null.
 * @param change puts a changed pile on screen.
 */
internal class MoreStories(
    private val scope: CoroutineScope,
    private val read: suspend (alreadyShown: Int) -> DataResult<StoryListAnswer>,
    private val pile: () -> StoryPile?,
    private val change: ((StoryPile) -> StoryPile) -> Unit,
) {
    /** Loads the next ones, once at a time. */
    fun load() {
        val current = pile() ?: return
        if (current.isLoadingMore || !current.hasMore) return
        change { it.copy(isLoadingMore = true, hasMoreFailed = false) }
        scope.launch {
            when (val next = read(current.stories.size)) {
                is DataResult.Success -> change { it.with(next.value) }
                is DataResult.Failure -> change { it.copy(isLoadingMore = false, hasMoreFailed = true) }
            }
        }
    }
}
