/*
 * Tests how the copies of an account are asked for, kept and replaced (S1-E16-41).
 * Who calls it: Gradle.
 * What it calls next: DataCopyRepository with prepared answers.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import tech.ghemotoc.core.database.FinishDataExportRpc
import tech.ghemotoc.core.database.RequestDataExportRpc

private fun row(id: String, state: String, day: String) =
    """{"id":"$id","state":"$state","file_name":"u/$id.zip","file_size":null,"story_count":null,"created_at":"2026-12-${day}T10:00:00+00:00","ready_at":null,"expires_at":null}"""

private val rows = "[${row("old", "ready", "01")},${row("new", "requested", "28")},${row("middle", "ready", "20")}]"

class DataCopyRepositoryTest {
    private val files = FakeAccountFiles()
    private val calls = FakeDatabaseCalls("""{"export_id":"new","file_name":"u/new.zip"}""")
    private val copies = DataCopyRepository(calls, PreparedTables(mapOf("exports" to rows)), files)

    @Test
    fun the_newest_copy_comes_first_and_only_a_ready_one_can_be_opened() = runTest {
        val all = assertIs<DataResult.Success<List<DataCopy>>>(copies.copies()).value

        assertEquals(listOf("new", "middle", "old"), all.map { it.id })
        assertEquals(listOf("middle", "old"), all.filter { it.isReady }.map { it.id })
    }

    @Test
    fun a_new_copy_replaces_the_ready_ones_before_it() = runTest {
        val copy = assertIs<DataResult.Success<OpenCopy>>(copies.open()).value

        assertIs<DataResult.Success<Unit>>(copies.keep(copy, byteArrayOf(1), storyCount = 2))

        assertEquals(listOf(RequestDataExportRpc.NAME, FinishDataExportRpc.NAME), calls.names)
        assertEquals(listOf("u/new.zip"), files.sent)
        assertEquals(setOf("u/old.zip", "u/middle.zip"), files.deleted.toSet())
    }

    @Test
    fun a_copy_that_could_not_be_sent_leaves_the_older_ones() = runTest {
        val offline = FakeAccountFiles(problem = DataProblem.Offline)
        val repository = DataCopyRepository(calls, PreparedTables(mapOf("exports" to rows)), offline)

        assertEquals(DataResult.Failure(DataProblem.Offline), repository.keep(OpenCopy("new", "u/new.zip"), byteArrayOf(1), storyCount = 2))
        assertTrue(offline.deleted.isEmpty())
        assertTrue(calls.names.isEmpty(), "The account never hears of a copy it doesn't have")
    }
}
