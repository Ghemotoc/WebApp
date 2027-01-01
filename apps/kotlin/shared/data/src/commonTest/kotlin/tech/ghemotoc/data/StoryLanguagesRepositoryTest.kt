/*
 * Tests what the app reads of a story's languages, a translated chapter and a chapter's earlier
 * versions (S1-E16-40).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

private const val EDITIONS = """{"first_edition_slug":"salt","languages_max":3,"editions":[
  {"slug":"salt","language_code":"en","title":"Salt","blurb":"","is_first_edition":true,"chapters_in_story":3,"chapters_published":3,"is_public":true},
  {"slug":"sare","language_code":"ro","title":"Sare","blurb":"O insulă.","is_first_edition":false,"chapters_in_story":3,"chapters_published":1,"is_public":false}]}"""

private const val CHAPTERS = """[
  {"number":1,"kind":"prologue","kind_number":null,"original_code":"a1","original_title":"Tide","original_status":"published","code":"b1","title":"Maree","status":"published","word_count":10,"draft_saved_at":null},
  {"number":2,"kind":"chapter","kind_number":1,"original_code":"a2","original_title":null,"original_status":"draft","code":null,"title":null,"status":null,"word_count":null,"draft_saved_at":null}]"""

class StoryLanguagesRepositoryTest {
    private fun languages(answer: String) = FakeDatabaseCalls(answer).let { it to StoryLanguagesRepository(it) }

    @Test
    fun aStoryIsReadInEveryLanguageItHas() = runTest {
        val (_, repository) = languages(EDITIONS)
        val editions = assertIs<DataResult.Success<StoryEditions>>(repository.editions("sare")).value
        assertEquals("salt", editions.original?.slug)
        assertEquals("O insulă.", editions.named("sare")?.blurb)
        assertNull(editions.named("other"))
        assertEquals(3, editions.mostLanguages)
    }

    @Test
    fun aStoryOfSomeoneElseIsNotFound() = runTest {
        val (_, repository) = languages("null")
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository.editions("salt"))
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository.chapters("sare"))
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository.source("b1"))
    }

    @Test
    fun aChapterSaysHowFarItsTranslationIs() = runTest {
        val (_, repository) = languages(CHAPTERS)
        val (first, second) = assertIs<DataResult.Success<List<TranslationChapter>>>(repository.chapters("sare")).value
        assertEquals(TranslationStage.Published, first.stage)
        assertEquals(TranslationStage.NotStarted, second.stage)
        assertEquals(false, second.isOriginalPublished)
        assertEquals(1, second.shownNumber)
    }

    @Test
    fun aNewLanguageSaysWhatBecameOfIt() = runTest {
        val answers = mapOf(
            """{"outcome":"ok","slug":"sare"}""" to LanguageAnswer.Done("sare"),
            """{"outcome":"language_taken"}""" to LanguageAnswer.Taken,
            """{"outcome":"too_many"}""" to LanguageAnswer.TooMany,
            """{"outcome":"not_active"}""" to LanguageAnswer.NotActive,
            """{"outcome":"not_found"}""" to LanguageAnswer.Failed,
        )
        for ((json, answer) in answers) {
            val (calls, repository) = languages(json)
            assertEquals(answer, repository.add("salt", "ro", "Sare", ""))
            assertEquals(listOf("add_story_language"), calls.names)
        }
    }

    @Test
    fun startingATranslationGivesItsCode() = runTest {
        assertEquals(DataResult.Success("b2"), languages("""{"outcome":"ok","code":"b2"}""").second.start("sare", "a2"))
        assertEquals(
            DataResult.Failure(DataProblem.NotAllowed),
            languages("""{"outcome":"not_active"}""").second.start("sare", "a2"),
        )
    }

    @Test
    fun theOriginalOfATranslationKeepsItsLines() = runTest {
        val json = """{"language_code":"ro","original":{"language_code":"en","story_slug":"salt","title":null,"body":"One\n\nTwo","is_published":true}}"""
        val source = assertIs<DataResult.Success<TranslationSource>>(languages(json).second.source("b1")).value
        assertEquals("ro", source.languageCode)
        assertEquals("", source.original.title)
        assertEquals("One\n\nTwo", source.original.body)
    }

    @Test
    fun earlierVersionsSayWhyTheyWereKept() = runTest {
        val json = """{"outcome":"ok","versions":[
          {"id":"v2","created_at":"2026-12-28T12:40:00Z","reason":"published","word_count":120},
          {"id":"v1","created_at":"2026-12-27T20:40:00Z","reason":"something new","word_count":100}]}"""
        val tables = PreparedTables(mapOf("chapter_revisions" to """[{"title":null,"body":"It snowed."}]"""))
        val history = ChapterHistoryRepository(FakeDatabaseCalls(json), tables)
        val versions = assertIs<DataResult.Success<List<ChapterVersion>>>(history.versions("ch4")).value
        assertEquals(listOf(VersionReason.Published, VersionReason.Autosave), versions.map { it.reason })
        assertEquals(DataResult.Success(ChapterWords("", "It snowed.")), history.words("v2"))
    }

    @Test
    fun aVersionThatIsNoLongerKeptIsNotFound() = runTest {
        val history = ChapterHistoryRepository(FakeDatabaseCalls("""{"outcome":"not_found"}"""), PreparedTables(mapOf("chapter_revisions" to "[]")))
        assertEquals(DataResult.Failure(DataProblem.NotFound), history.versions("ch4"))
        assertEquals(DataResult.Failure(DataProblem.NotFound), history.words("v9"))
    }
}
