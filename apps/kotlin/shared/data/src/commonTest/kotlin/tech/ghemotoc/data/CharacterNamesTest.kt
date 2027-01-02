/* The names for characters: the letters, the search for a language and what the database is asked (S1-E16-83). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive

class CharacterNamesTest {
    /** Answers every question with [json] and keeps the last one. */
    private class OneAnswer(private val json: String) : DatabaseCalls {
        var asked: Pair<String, JsonObject?>? = null

        override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
            asked = name to args
            return DataResult.Success(DataJson.decodeFromString(result, json))
        }
    }

    private val languages = listOf(
        ListedLanguage("swedish", "sv", "Swedish", listOf("a", "a-ring")),
        ListedLanguage("old-norse", null, "Old Norse"),
        ListedLanguage("spanish", "es", "Spanish"),
        ListedLanguage("not-known"),
    )

    private fun like(typed: String) =
        languagesLike(languages, typed) { mapOf("sv" to "svenska", "es" to "español")[it].orEmpty() }.map { it.slug }

    @Test
    fun aLanguageIsFoundByItsNameHereAndItsOwnName() {
        assertEquals(listOf("swedish"), like("Sve"))
        assertEquals(listOf("spanish"), like("espanol"))
        assertEquals(listOf("old-norse"), like("norse"))
        // The middle of a word is no start.
        assertEquals(emptyList(), like("dish"))
    }

    @Test
    fun withNothingTypedEveryLanguageShowsAlsoTheNamesWithoutOne() = assertEquals(4, like("  ").size)

    @Test
    fun aLetterReadsAsPeopleWriteIt() {
        assertEquals("T", letterOfSlug("t"))
        assertEquals("Å", letterOfSlug("a-ring"))
        assertEquals("#", letterOfSlug("other"))
    }

    @Test
    fun anyLanguageAndAnyLetterAreLeftOutOfTheQuestion() = runTest {
        val database = OneAnswer("""[{"name":"Ylva","meaning":"She-wolf","languages":[{"slug":"swedish","code":"sv","first_one":"Swedish first name"}]}]""")
        val names = CharacterNamesRepository(database, "en")
        val name = assertIs<DataResult.Success<List<CharacterName>>>(names.random(NamesWish(NamesKind.First), 1)).value.single()
        assertEquals("sv", name.spokenLanguage)
        assertEquals("Swedish first name", name.languages.single().one(NamesKind.First))
        assertEquals(setOf("how_many", "wanted_kind", "wanted_language"), database.asked?.second?.keys)
        assertEquals("1", database.asked?.second?.get("how_many")?.jsonPrimitive?.content)
    }

    @Test
    fun aPageThatIsNotThereIsNullAndNotAProblem() = runTest {
        val names = CharacterNamesRepository(OneAnswer("null"), "en")
        assertNull(assertIs<DataResult.Success<NamesPage?>>(names.page(NamesKind.Last, "klingon")).value)
    }

    @Test
    fun aSearchSaysWhenItFoundOnlyTheSpelling() = runTest {
        val names = CharacterNamesRepository(OneAnswer("""{"names":[{"name":"Sofia","meaning":null}],"is_spelling":true}"""), "en")
        assertEquals(true, assertIs<DataResult.Success<FoundNames>>(names.withMeaning(NamesKind.First, null, "sofa")).value.isSpelling)
    }
}
