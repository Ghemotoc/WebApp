package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import tech.ghemotoc.core.database.BrowseStoriesRpc
import kotlin.test.Test
import kotlin.test.assertEquals

class DatabaseCallsTest {
    @Test
    fun aWholeNumberIsSentWithoutADecimalPoint() = runTest {
        val calls = FakeDatabaseCalls("[]")
        val args = BrowseStoriesRpc.Args(listKind = "updated", pageSize = 20.0)
        calls.call(BrowseStoriesRpc.NAME, args, BrowseStoriesRpc.Args.serializer(), BrowseStoriesRpc.result)

        // Postgres refuses "20.0" for an integer argument.
        assertEquals("20", calls.sentArgs.single()!!.getValue("page_size").toString())
    }

    @Test
    fun onlyWholeNumbersChange() {
        val sent = DataJson.parseToJsonElement("""{"half":0.5,"text":"3.0","list":[1.0,null,true],"inside":{"n":-2.0}}""")
        assertEquals(
            """{"half":0.5,"text":"3.0","list":[1,null,true],"inside":{"n":-2}}""",
            sent.withWholeNumbers().toString(),
        )
    }
}
