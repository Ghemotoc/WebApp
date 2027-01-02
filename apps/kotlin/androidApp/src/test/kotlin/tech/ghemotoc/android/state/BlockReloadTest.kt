/*
 * Open pages read themselves again after a block, so the blocked person's words go (S1-E16-92).
 */
package tech.ghemotoc.android.state

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.PagedLoader

/** A database in which a block works, or doesn't. */
private class BlockingDatabase(private val works: Boolean) : DatabaseCalls {
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> =
        if (works) DataResult.Success(DataJson.decodeFromString(result, "true")) else DataResult.Failure(DataProblem.Offline)
}

class BlockReloadTest {
    private val scope = CoroutineScope(Dispatchers.Unconfined + Job())
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private var words: DataResult<String> = DataResult.Success("Words of inkwolf")
    private val page = PageLoader(scope, signIn) { words }
    private val list = PagedLoader<String, String>(scope, signIn, first = "salt", idOf = { it }) { _, _, _ ->
        when (val answer = words) {
            is DataResult.Success -> DataResult.Success(Listed(1, listOf(answer.value)))
            is DataResult.Failure -> answer
        }
    }

    private fun block(works: Boolean = true) = runBlocking { BlockRepository(BlockingDatabase(works)).setBlock("inkwolf", shouldBlock = true) }

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a page that may not be read any more goes`() {
        words = DataResult.Failure(DataProblem.NotFound)
        block()
        assertEquals(ScreenState.Problem(DataProblem.NotFound), page.state.value)
    }

    @Test
    fun `a page and a list show what is left`() {
        words = DataResult.Success("Words of Lia")
        block()
        assertEquals("Words of Lia", page.page)
        assertEquals(listOf("Words of Lia"), (list.state.value as ScreenState.Ready).value.items)
    }

    @Test
    fun `a block that failed changes nothing`() {
        words = DataResult.Success("Words of Lia")
        block(works = false)
        assertEquals("Words of inkwolf", page.page)
    }
}
