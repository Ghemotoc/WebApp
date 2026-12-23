/*
 * Blocking a writer: once, and again after a failure (APPS-HUB-2).
 */
package tech.ghemotoc.android.people

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.ui.people.BlockFlow
import tech.ghemotoc.ui.people.BlockStep

/** Answers set_block() with the new state, or with [problem]. */
private class FakeBlockDatabase : DatabaseCalls {
    val blocked = mutableListOf<String>()
    var problem: DataProblem? = null

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        blocked.add(checkNotNull(args).getValue("target_handle").jsonPrimitive.content)
        problem?.let { return DataResult.Failure(it) }
        return DataResult.Success(DataJson.decodeFromString(result, "true"))
    }
}

class BlockFlowTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeBlockDatabase()
    private val flow = BlockFlow(scope, BlockRepository(database))

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a block goes out once`() {
        flow.block("inkwolf")
        flow.block("inkwolf")
        assertEquals(listOf("inkwolf"), database.blocked)
        assertEquals(BlockStep.Blocked, flow.step.value)
    }

    @Test
    fun `a failed block can be tried again`() {
        database.problem = DataProblem.Offline
        flow.block("inkwolf")
        assertEquals(BlockStep.Failed, flow.step.value)
        database.problem = null
        flow.block("inkwolf")
        assertEquals(BlockStep.Blocked, flow.step.value)
    }

    @Test
    fun `closing the dialog forgets a failed try`() {
        database.problem = DataProblem.Offline
        flow.block("inkwolf")
        flow.close()
        assertEquals(BlockStep.Asking, flow.step.value)
    }
}
