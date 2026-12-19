package tech.ghemotoc.data

import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals

class ScreenStateTest {
    @Test
    fun eachAnswerBecomesItsOwnState() {
        assertEquals(ScreenState.Ready(listOf(1)), DataResult.Success(listOf(1)).toScreenState { it.isEmpty() })
        assertEquals(ScreenState.Empty, DataResult.Success(emptyList<Int>()).toScreenState { it.isEmpty() })
        assertEquals(ScreenState.Problem(DataProblem.Offline), DataResult.Failure(DataProblem.Offline).toScreenState())
    }

    @Test
    fun theLoaderShowsLoadingThenTheAnswer() = runTest {
        val loader = ScreenStateLoader<String>(backgroundScope)
        val answer = CompletableDeferred<DataResult<String>>()

        loader.load { answer.await() }
        runCurrent()
        assertEquals(ScreenState.Loading, loader.state.value)

        answer.complete(DataResult.Success("story"))
        runCurrent()
        assertEquals(ScreenState.Ready("story"), loader.state.value)
    }

    @Test
    fun aSecondLoadReplacesTheFirst() = runTest {
        val loader = ScreenStateLoader<String>(backgroundScope)
        val slow = CompletableDeferred<DataResult<String>>()

        loader.load { slow.await() }
        runCurrent()
        loader.load { DataResult.Success("second") }
        runCurrent()
        // The first call was cancelled, so its late answer never shows.
        slow.complete(DataResult.Success("first"))
        runCurrent()
        assertEquals(ScreenState.Ready("second"), loader.state.value)
    }
}
