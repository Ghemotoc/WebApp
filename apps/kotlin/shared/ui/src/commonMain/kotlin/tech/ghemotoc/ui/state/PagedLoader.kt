/*
 * A list that grows as the reader scrolls (APPS-HUB-5): stories, or the writers a search finds.
 * Who calls it: the view models of Search and of a full list, with their own scope.
 * What it calls next: the screen's repository, through [fetch].
 */
package tech.ghemotoc.ui.state

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState

/**
 * The part of a list on screen.
 *
 * @property total how many the whole list holds.
 * @property hasMoreFailed the next page didn't come; the reader can ask again.
 */
data class Listed<Item>(val total: Int, val items: List<Item>, val hasMoreFailed: Boolean = false) {
    /** True while the list goes on past what is on screen. */
    val hasMore: Boolean get() = items.size < total
}

/**
 * Loads a list a page at a time and follows the sign-in state: a member's list can differ from a
 * visitor's. After a block or an unblock it lists again, from the top (S1-E16-92).
 *
 * @param first what to list from the start, or null to wait for [show].
 * @param idOf tells two items apart.
 * @param fetch reads one page: what is asked, for a member or a visitor, after so many items.
 */
class PagedLoader<Request : Any, Item>(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    first: Request? = null,
    private val idOf: (Item) -> String,
    private val fetch: suspend (Request, isMember: Boolean, offset: Int) -> DataResult<Listed<Item>>,
) {
    private val currentRequest = MutableStateFlow(first)
    private val currentState = MutableStateFlow<ScreenState<Listed<Item>>>(ScreenState.Loading)
    private var signIn = SignInState.Checking
    private var running: Job? = null

    /** What is listed now, with its filters and order. */
    val request: StateFlow<Request?> = currentRequest.asStateFlow()

    /** What the screen draws. An empty list is Ready, because each page says it in its own words. */
    val state: StateFlow<ScreenState<Listed<Item>>> = currentState.asStateFlow()

    init {
        scope.launch {
            signInState.distinctUntilChanged().collect {
                signIn = it
                load()
            }
        }
        scope.launch { BlockRepository.changes.collect { load() } }
    }

    /** Lists something else, or the same with other filters; null stops and lists nothing. */
    fun show(request: Request?) {
        // The same search after a problem is another try.
        if (request == currentRequest.value && currentState.value !is ScreenState.Problem) return
        // The old list goes first, so nobody sees it under the new name.
        currentState.value = ScreenState.Loading
        currentRequest.value = request
        load()
    }

    /** Try again on Could not load. */
    fun tryAgain() = load()

    /** The first page, from the top. */
    private fun load() {
        // An answer for the last list must never land in this one.
        running?.cancel()
        currentState.value = ScreenState.Loading
        val wanted = currentRequest.value
        // While the saved session is still being read, nobody knows whose list to load.
        if (wanted == null || signIn == SignInState.Checking) return
        running = scope.launch {
            currentState.value = when (val answer = fetch(wanted, signIn == SignInState.SignedIn, 0)) {
                is DataResult.Failure -> ScreenState.Problem(answer.problem)
                is DataResult.Success -> ScreenState.Ready(answer.value)
            }
        }
    }

    /** Changes what is listed after the reader did something, such as opening what was new. */
    fun change(edit: (Item) -> Item) {
        val shown = (currentState.value as? ScreenState.Ready)?.value ?: return
        currentState.value = ScreenState.Ready(shown.copy(items = shown.items.map(edit)))
    }

    /** The reader came to the end of what is shown. */
    fun loadMore() {
        val shown = (currentState.value as? ScreenState.Ready)?.value ?: return
        val wanted = currentRequest.value ?: return
        if (!shown.hasMore || running?.isActive == true) return
        running = scope.launch {
            val answer = fetch(wanted, signIn == SignInState.SignedIn, shown.items.size)
            // A change made meanwhile stays.
            val now = (currentState.value as? ScreenState.Ready)?.value ?: shown
            currentState.value = ScreenState.Ready(withNextPage(now, answer))
        }
    }

    /** The list with its next page, or with the news that the page didn't come. */
    private fun withNextPage(shown: Listed<Item>, next: DataResult<Listed<Item>>): Listed<Item> {
        if (next !is DataResult.Success) return shown.copy(hasMoreFailed = true)
        // Something published meanwhile moves the others down a place, so one can come twice.
        val known = shown.items.mapTo(mutableSetOf(), idOf)
        val items = shown.items + next.value.items.filter { idOf(it) !in known }
        // Nothing new is the end, whatever the count says: asking on would never stop.
        val isEnd = items.size == shown.items.size
        return Listed(if (isEnd) items.size else maxOf(next.value.total, items.size), items)
    }
}
