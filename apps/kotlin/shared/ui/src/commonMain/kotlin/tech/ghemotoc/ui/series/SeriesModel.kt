/*
 * Makes a series, changes its books and carries what each book brings into the series' Atlas
 * (S1-E16-28; boards E39 to E41c).
 * Who calls it: SeriesScreen.
 * What it calls next: SeriesRepository for the series, WritingRepository for the member's stories.
 *
 * A new series is only a list on the phone until "Make the series". A series that exists changes
 * at once with every tap.
 */
package tech.ghemotoc.ui.series

import androidx.compose.runtime.Composable
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MySeries
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.SeriesChoices
import tech.ghemotoc.data.SeriesJoin
import tech.ghemotoc.data.map
import tech.ghemotoc.data.then
import tech.ghemotoc.ui.library.LibraryPageLoader

/** The most letters in a series' name (the database's limit). */
internal const val LONGEST_SERIES_NAME = 120

/**
 * What the page works with.
 *
 * @property series the series the story is in, or null before there is one.
 * @property stories the member's own stories.
 * @property ids each story's ID by its address, for the series functions.
 * @property taken the addresses of the stories that are in a series.
 */
internal data class SeriesContent(
    val series: MySeries?,
    val stories: List<MyStory>,
    val ids: Map<String, String>,
    val taken: Set<String>,
) {
    /** The stories that can still be added to [books]. */
    fun freeStories(books: List<String>): List<MyStory> = stories.filter { it.slug !in taken && it.slug !in books }

    fun storyNamed(slug: String): MyStory? = stories.firstOrNull { it.slug == slug }
}

/**
 * What the writer is doing.
 *
 * @property draftBooks the books of a new series, in order.
 * @property isBusy true while a change is being saved.
 * @property failure why the last change didn't save, or null.
 * @property joining the books whose items wait for the writer's choice; the first is on screen.
 */
internal data class SeriesState(
    val draftBooks: List<String>,
    val isBusy: Boolean = false,
    val failure: DataResult.Failure? = null,
    val joining: List<SeriesJoin> = emptyList(),
)

/** Keeps the page while the phone turns. @param storySlug the story the page was opened from. */
internal class SeriesModel(private val backend: GhemotocBackend, private val storySlug: String) : ViewModel() {
    private val current = MutableStateFlow(SeriesState(listOf(storySlug)))

    /** Loads the series and the stories. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState, read = ::readContent)

    val state: StateFlow<SeriesState> = current.asStateFlow()

    /** The member's series, stories and IDs, one after the other: the page needs the three. */
    private suspend fun readContent(): DataResult<SeriesContent> = backend.series.mine().then { series ->
        backend.writing.stories().then { stories ->
            backend.series.storyIds().map { ids ->
                val mine = series.firstOrNull { one -> one.books.any { it.slug == storySlug } }
                SeriesContent(mine, stories, ids, series.flatMap { it.books }.map { it.slug }.toSet())
            }
        }
    }

    /** Makes the series from the list, then asks about what its books bring. */
    fun make(name: String) = change {
        val books = current.value.draftBooks
        backend.series.make(name, books.mapNotNull(::idOf)).then { seriesSlug -> readJoins(seriesSlug, books.drop(1)) }
    }

    /** Gives the series another name. */
    fun rename(name: String, onSaved: () -> Unit) {
        val series = loader.content?.series ?: return
        change(onSaved) { backend.series.rename(series.slug, name).map { emptyList() } }
    }

    /** Deletes the series; its books stay as separate stories. */
    fun delete(onDeleted: () -> Unit) {
        val series = loader.content?.series ?: return
        change(onDeleted) { backend.series.delete(series.slug).map { emptyList() } }
    }

    /** Adds a story as the last book. */
    fun add(slug: String, onAdded: () -> Unit) {
        val series = loader.content?.series
        if (series == null) {
            current.update { it.copy(draftBooks = it.draftBooks + slug) }
            onAdded()
            return
        }
        change(onAdded) {
            backend.series.addBook(series.slug, idOf(slug).orEmpty()).then { readJoins(series.slug, listOf(slug)) }
        }
    }

    /** Takes a book out; it keeps its own Atlas. */
    fun takeOut(slug: String) {
        val series = loader.content?.series
        if (series == null) {
            current.update { it.copy(draftBooks = it.draftBooks - slug) }
        } else {
            change { backend.series.removeBook(series.slug, idOf(slug).orEmpty()).map { emptyList() } }
        }
    }

    /** Moves a book one place. */
    fun move(slug: String, isEarlier: Boolean) {
        val series = loader.content?.series
        if (series == null) {
            current.update { it.copy(draftBooks = moved(it.draftBooks, slug, isEarlier)) }
        } else {
            change { backend.series.moveBook(series.slug, idOf(slug).orEmpty(), isEarlier).map { emptyList() } }
        }
    }

    /** Carries out the choices about the book on screen, then goes on with the next one. */
    fun join(choices: SeriesChoices) {
        val join = current.value.joining.firstOrNull() ?: return
        val next = current.value.joining.drop(1)
        change { backend.series.join(join.series.slug, join.book.slug, choices).map { next } }
    }

    /** Leaves what the book on screen brings where it is: in the book. */
    fun leaveInBook() = current.update { it.copy(joining = it.joining.drop(1), failure = null) }

    /** The writer has seen why it didn't save. */
    fun failureSeen() = current.update { it.copy(failure = null) }

    private fun idOf(slug: String): String? = loader.content?.ids?.get(slug)

    /**
     * What each of [books] brings, without those that bring nothing.
     *
     * The series is saved by now. When this can't be read the books keep what is theirs, which is
     * also what happens when the writer leaves the question, so the failure isn't passed on.
     */
    private suspend fun readJoins(seriesSlug: String, books: List<String>): DataResult<List<SeriesJoin>> =
        DataResult.Success(
            books.mapNotNull { (backend.series.joinChoices(seriesSlug, it) as? DataResult.Success)?.value }.filter { it.bringsAnything },
        )

    /** Saves one change at a time, then reads the page again. @param send its answer is what is left to ask about. */
    private fun change(onSaved: () -> Unit = {}, send: suspend () -> DataResult<List<SeriesJoin>>) {
        if (current.value.isBusy) return
        current.update { it.copy(isBusy = true, failure = null) }
        viewModelScope.launch {
            when (val answer = send()) {
                is DataResult.Failure -> current.update { it.copy(isBusy = false, failure = answer) }
                is DataResult.Success -> {
                    current.update { it.copy(isBusy = false, joining = answer.value) }
                    loader.reloadAfterChange()
                    onSaved()
                }
            }
        }
    }
}

/** [books] with [slug] one place earlier or later; the same list when it can't go further. */
fun moved(books: List<String>, slug: String, isEarlier: Boolean): List<String> {
    val from = books.indexOf(slug)
    val to = if (isEarlier) from - 1 else from + 1
    if (from < 0 || to !in books.indices) return books
    return books.toMutableList().apply { add(to, removeAt(from)) }
}
