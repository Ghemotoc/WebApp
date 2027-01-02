/*
 * Tests how the member's data requests are read and answered (S1-E16-100).
 * Who calls it: Gradle.
 * What it calls next: DataRequestRepository with prepared answers.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest

/** One row of my_data_requests(). */
private fun row(identity: String, state: String, files: String = "[]") =
    """{"reference":"D-000012","request_type":"delete","channel":"email","received_on":"2026-12-27","deadline":"2027-01-27",""" +
        """"extension_reason":null,"identity":"$identity","state":"$state","files":$files}"""

class DataRequestRepositoryTest {
    private suspend fun read(row: String): DataRequest {
        val answer = DataRequestRepository(FakeDatabaseCalls("[$row]"), FakeAccountFiles()).requests()
        return assertIs<DataResult.Success<List<DataRequest>>>(answer).value.single()
    }

    @Test
    fun only_an_open_request_we_asked_about_waits_for_a_yes_or_no() = runTest {
        assertTrue(read(row("asked", "open")).asksWhoSentIt)
        assertFalse(read(row("asked", "closed")).asksWhoSentIt)
        assertFalse(read(row("not_needed", "open")).asksWhoSentIt)
        assertTrue(read(row("confirmed", "open")).isConfirmed)
        assertTrue(read(row("denied", "open")).isDenied)
    }

    @Test
    fun the_yes_or_no_goes_to_the_same_function_as_on_the_website() = runTest {
        val calls = FakeDatabaseCalls("\"denied\"")
        assertEquals(DataResult.Success(Unit), DataRequestRepository(calls, FakeAccountFiles()).answer("D-000012", isMine = false))
        assertEquals(listOf("answer_data_request"), calls.names)
        assertEquals("""{"is_mine":false,"request_reference":"D-000012"}""", calls.sentArgs.single().toString())
    }

    @Test
    fun a_file_of_a_copy_is_saved_under_its_own_name() = runTest {
        val files = """[{"file_name":"u/1.docx","display_name":"rain.docx","file_size":null,"expires_at":"2027-01-03T16:00:00Z"}]"""
        val file = read(row("not_needed", "closed", files)).files.single()
        val address = DataRequestRepository(FakeDatabaseCalls("[]"), FakeAccountFiles()).address(file)
        assertEquals(DataResult.Success("https://files.example/u/1.docx?download=rain.docx"), address)
    }
}
