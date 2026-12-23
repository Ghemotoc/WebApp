package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals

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
}
