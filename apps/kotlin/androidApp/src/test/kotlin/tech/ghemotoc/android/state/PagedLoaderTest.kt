/* A list that grows as the reader scrolls (APPS-HUB-5). */
package tech.ghemotoc.android.state

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.PagedLoader

class PagedLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedOut)
    private val asked = mutableListOf<Pair<String, Int>>()
    private var answer: suspend (String, Int) -> DataResult<Listed<String>> = { list, after ->
        DataResult.Success(Listed(total = 5, items = (after until minOf(after + 2, 5)).map { "$list$it" }))
    }
    private val loader = PagedLoader<String, String>(scope, signIn, first = "a", idOf = { it }) { list, _, after ->
        asked.add(list to after)
        answer(list, after)
    }

    private fun shown() = (loader.state.value as ScreenState.Ready).value

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `pages come one after another until the end`() {
        assertEquals(listOf("a0", "a1"), shown().items)
        repeat(4) { loader.loadMore() }
        assertEquals(listOf("a0", "a1", "a2", "a3", "a4"), shown().items)
        assertEquals(listOf("a" to 0, "a" to 2, "a" to 4), asked)
    }

    @Test
    fun `a page that doesn't come keeps the list and can be asked for again`() {
        val works = answer
        answer = { _, _ -> DataResult.Failure(DataProblem.Offline) }
        loader.loadMore()
        assertEquals(Listed(5, listOf("a0", "a1"), hasMoreFailed = true), shown())
        answer = works
        loader.loadMore()
        assertEquals(Listed(5, listOf("a0", "a1", "a2", "a3")), shown())
    }

    @Test
    fun `an item that comes twice is shown once`() {
        answer = { _, _ -> DataResult.Success(Listed(5, listOf("a1", "a2"))) }
        loader.loadMore()
        assertEquals(listOf("a0", "a1", "a2"), shown().items)
    }

    @Test
    fun `a page with nothing new is the end, whatever the count says`() {
        answer = { _, _ -> DataResult.Success(Listed(5, listOf("a0", "a1"))) }
        loader.loadMore()
        assertEquals(false, shown().hasMore)
    }

    @Test
    fun `a late answer never lands in the next list`() {
        val late = CompletableDeferred<DataResult<Listed<String>>>()
        val works = answer
        answer = { _, _ -> late.await() }
        loader.show("b")
        answer = works
        loader.show("c")
        late.complete(DataResult.Success(Listed(1, listOf("late"))))
        assertEquals(listOf("c0", "c1"), shown().items)
    }

    @Test
    fun `a next page on its way isn't asked for twice`() {
        val slow = CompletableDeferred<DataResult<Listed<String>>>()
        answer = { _, _ -> slow.await() }
        repeat(3) { loader.loadMore() }
        assertEquals(2, asked.size)
    }

    @Test
    fun `signing in loads the list again from the top`() {
        loader.loadMore()
        signIn.value = SignInState.SignedIn
        assertEquals(listOf("a0", "a1"), shown().items)
    }

    @Test
    fun `nothing is asked while the saved session is still being read`() {
        signIn.value = SignInState.Checking
        asked.clear()
        loader.show("b")
        assertEquals(emptyList(), asked)
        assertEquals(ScreenState.Loading, loader.state.value)
    }
}
