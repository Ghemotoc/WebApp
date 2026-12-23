/*
 * One bookshelf's page: its stories, and taking one off or moving it (APPS-LIB-1; boards C02,
 * C02b and C02c).
 * Who calls it: ShelfViewModel, with its own scope.
 * What it calls next: LibraryRepository.
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** A shelf and the stories on it read so far. */
data class ShelfContent(val shelf: ShelfAnswer, val pile: StoryPile)

/** What just happened, for the bar at the foot. */
sealed interface ShelfNotice {
    /** A story came off the shelf; Undo puts it back. */
    data class Removed(val storySlug: String, val storyTitle: String, val shelfName: String) : ShelfNotice

    /** A story went to another shelf. */
    data class Moved(val storyTitle: String, val shelfName: String) : ShelfNotice

    /** The change didn't save, and why. */
    data class Failed(val why: ShelfRefusal) : ShelfNotice
}

/**
 * The page's state and actions.
 *
 * @param shelfId which shelf.
 */
class ShelfModel(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: LibraryRepository,
    private val shelfId: String,
) {
    private val currentNotice = MutableStateFlow<ShelfNotice?>(null)
    private val currentlyGone = MutableStateFlow(false)
    private val currentOtherShelves = MutableStateFlow<ScreenState<List<ShelfAnswer>>>(ScreenState.Loading)

    /** True once the shelf was on screen, so its absence means it was deleted. */
    private var hasBeenShown = false

    /** How many stories are on screen, for reading as many again. */
    private var storiesShown = 0

    /** Loads the shelf. */
    val loader = LibraryPageLoader(scope, signInState) { readShelf() }

    /** The bar at the foot, or null. */
    val notice: StateFlow<ShelfNotice?> = currentNotice.asStateFlow()

    /** True once a shelf that was on screen is deleted (on Edit shelf, or on another device). */
    val isGone: StateFlow<Boolean> = currentlyGone.asStateFlow()

    /** The member's other shelves, for Move to another shelf. */
    val otherShelves: StateFlow<ScreenState<List<ShelfAnswer>>> = currentOtherShelves.asStateFlow()

    private val more = MoreStories(
        scope = scope,
        read = { repository.stories(StoryListSource.Shelf, shelfId, it) },
        pile = { loader.content?.pile },
        change = { change ->
            loader.update { content ->
                val pile = change(content.pile)
                storiesShown = pile.stories.size
                content.copy(pile = pile)
            }
        },
    )

    /** The reader reached the end of what is shown. */
    fun loadMore() = more.load()

    /** Takes [story] off; it goes at once and comes back if that didn't save. */
    fun remove(story: StoryCardAnswer) {
        val shelf = loader.content?.shelf ?: return
        takeOffScreen(story)
        scope.launch {
            val refusal = repository.setOnShelf(shelfId, story.slug, isOn = false)
            finish(refusal) { ShelfNotice.Removed(story.slug, story.title, shelf.name) }
        }
    }

    /** Puts a story just taken off back. */
    fun undo(removed: ShelfNotice.Removed) {
        currentNotice.value = null
        scope.launch {
            val refusal = repository.setOnShelf(shelfId, removed.storySlug, isOn = true)
            if (refusal != null) currentNotice.value = ShelfNotice.Failed(refusal)
            loader.reloadAfterChange()
        }
    }

    /** Reads the shelves a story can move to. */
    fun loadOtherShelves() {
        currentOtherShelves.value = ScreenState.Loading
        scope.launch {
            currentOtherShelves.value = when (val answer = repository.shelves()) {
                is DataResult.Success -> ScreenState.Ready(answer.value.filterNot { it.id == shelfId })
                is DataResult.Failure -> ScreenState.Problem(answer.problem)
            }
        }
    }

    /** Moves [story] to [target]: on there first, so a lost connection never loses the story. */
    fun move(story: StoryCardAnswer, target: ShelfAnswer) {
        takeOffScreen(story)
        scope.launch {
            val refusal = repository.setOnShelf(target.id, story.slug, isOn = true)
                ?: repository.setOnShelf(shelfId, story.slug, isOn = false)
            finish(refusal) { ShelfNotice.Moved(story.title, target.name) }
        }
    }

    /** The bar has been shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    /** Takes the story off the page before the database answers. */
    private fun takeOffScreen(story: StoryCardAnswer) {
        loader.update { content ->
            val shelf = content.shelf
            content.copy(
                shelf = shelf.copy(storyCount = (shelf.storyCount - 1).coerceAtLeast(0)),
                pile = content.pile.without(story.slug),
            )
        }
    }

    /** Says what happened; after a refusal the page is read again, so it shows what is true. */
    private fun finish(refusal: ShelfRefusal?, done: () -> ShelfNotice) {
        currentNotice.value = if (refusal == null) done() else ShelfNotice.Failed(refusal)
        if (refusal != null) loader.reloadAfterChange()
    }

    /** Reads the shelf and its first stories. */
    private suspend fun readShelf(): DataResult<ShelfContent> {
        val answer = repository.shelf(shelfId).then { shelf ->
            repository
                .stories(StoryListSource.Shelf, shelfId, atLeast = storiesShown)
                .map { ShelfContent(shelf, it.toPile()) }
        }
        when (answer) {
            is DataResult.Success -> hasBeenShown = true
            is DataResult.Failure ->
                if (hasBeenShown && answer.problem == DataProblem.NotFound) currentlyGone.value = true
        }
        return answer
    }
}
