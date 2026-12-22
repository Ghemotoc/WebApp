package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.time.Duration

/** Signs any file, so a test can see which one was asked for. */
private object FakeFileAddresses : FileAddresses {
    override suspend fun signed(bucket: String, path: String, life: Duration): DataResult<String> =
        DataResult.Success("signed:$bucket/$path for $life")
}

class HomeReadsTest {
    @Test
    fun aMemberWhoPickedNoLanguagesGetsAnEmptyList() = runTest {
        val calls = DatabaseByName(mapOf("my_reading_languages" to "null"))
        assertEquals(DataResult.Success(emptyList()), ReadingLanguagesRepository(calls).mine())
    }

    @Test
    fun savingLanguagesSendsThePickAndReturnsWhatWasKept() = runTest {
        val calls = DatabaseByName(mapOf("set_my_reading_languages" to """["sv","en"]"""))
        val saved = ReadingLanguagesRepository(calls).save(listOf("sv", "en", "sv"))
        assertEquals(DataResult.Success(listOf("sv", "en")), saved)
        val sent = JsonArray(listOf("sv", "en", "sv").map { JsonPrimitive(it) })
        assertEquals(sent, calls.sentArgs["set_my_reading_languages"]?.get("wanted"))
    }

    @Test
    fun anUploadedCoverComesWithASignedAddress() = runTest {
        val picture = """{"state":"visible","bucket":"covers","path":"a/b.webp"}"""
        val calls = DatabaseByName(mapOf("story_cover_picture" to picture))
        val cover = CoverRepository(calls, FakeFileAddresses).uploadedCover("under-the-lift")
        assertEquals(DataResult.Success("signed:covers/a/b.webp for 30m"), cover)
    }

    @Test
    fun aCoverThisReaderMayNotSeeHasNoAddress() = runTest {
        listOf("null", """{"state":"removed","bucket":null,"path":null}""").forEach { answer ->
            val calls = DatabaseByName(mapOf("story_cover_picture" to answer))
            val cover = CoverRepository(calls, FakeFileAddresses).uploadedCover("under-the-lift")
            assertEquals(DataResult.Success(null), cover)
        }
    }
}
