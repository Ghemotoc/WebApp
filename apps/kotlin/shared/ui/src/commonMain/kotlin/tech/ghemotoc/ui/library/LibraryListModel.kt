/*
 * One of the lists that fill by themselves: Reading, Saved for later or Finished (APPS-LIB-1).
 * Who calls it: LibraryListViewModel, with its own scope.
 * What it calls next: LibraryRepository.
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__shelves__empty__finished
import tech.ghemotoc.ui.resources.library__shelves__empty__reading
import tech.ghemotoc.ui.resources.library__shelves__empty__saved
import tech.ghemotoc.ui.resources.library__shelves__finished
import tech.ghemotoc.ui.resources.library__shelves__reading
import tech.ghemotoc.ui.resources.library__shelves__saved

/**
 * The lists.
 *
 * @property key the list's name in the database and in its route.
 * @property emptyLine how it fills, for an empty one.
 */
enum class OwnList(val key: String, val title: StringResource, val emptyLine: StringResource) {
    Reading("reading", Res.string.library__shelves__reading, Res.string.library__shelves__empty__reading),
    Saved("saved", Res.string.library__shelves__saved, Res.string.library__shelves__empty__saved),
    Finished("finished", Res.string.library__shelves__finished, Res.string.library__shelves__empty__finished),
    ;

    /** How many stories [counts] gives this list. */
    fun countIn(counts: ListCountsAnswer): Int = when (this) {
        Reading -> counts.reading
        Saved -> counts.saved
        Finished -> counts.finished
    }

    companion object {
        /** The list for [key]; Reading for a name from an older version of the app. */
        fun fromKey(key: String): OwnList = entries.firstOrNull { it.key == key } ?: Reading
    }
}

/** A list's stories, and the reader's place in the ones being read, by slug. */
data class OwnListContent(val pile: StoryPile, val places: Map<String, CardPlaceAnswer>)

/** The page's state. @param list which list. */
class LibraryListModel(
    scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: LibraryRepository,
    private val list: OwnList,
) {
    /** How many stories are on screen, for reading as many again. */
    private var storiesShown = 0

    /** Loads the list. */
    val loader = LibraryPageLoader(scope, signInState) { readList() }

    private val more = MoreStories(
        scope = scope,
        read = { repository.stories(StoryListSource.Library, list.key, it) },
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

    /** The first stories, with the places where a place says something: only on Reading. */
    private suspend fun readList(): DataResult<OwnListContent> {
        val stories = repository.stories(StoryListSource.Library, list.key, atLeast = storiesShown)
        return stories.then { answer ->
            if (list == OwnList.Reading) {
                repository.overview().map { OwnListContent(answer.toPile(), it.places) }
            } else {
                DataResult.Success(OwnListContent(answer.toPile(), emptyMap()))
            }
        }
    }
}
