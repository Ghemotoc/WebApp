package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.api.StoryPageAnswer
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

/** The story every answer below belongs to. */
private const val STORY =
    """"story":{"slug":"lift","title":"Under the Lift","language_code":"en",
       "writer":{"display_name":"Lia","handle":"lia","classic_author":null}}"""

/** A chapter answer with [extra] fields, as get_chapter() sends it. */
private fun chapterJson(extra: String = "") =
    """{$STORY,"id":"c1","code":"abc12345","title":"One","number":1,"total":2,"previous_code":null,
       "next_code":"def12345","published_at":"2026-12-01T10:00:00Z","edited_at":null,"minutes_to_read":3,
       "is_owner":null,"needs_sign_in":false,"is_teaser":false,"text_continues":false,
       "body":"Rain."$extra}"""

class StoryRepositoryTest {
    @Test
    fun aStoryPageReadsItsCoverWriterAndChapters() = runTest {
        val json = """{"id":"s1","slug":"lift","title":"Under the Lift","blurb":"A lift.","language_code":"en",
            "category_slug":"fiction","tags":["city"],"completion_status":"ongoing","comments_enabled":true,
            "cover":{"kind":"automatic","design":null,"background":null,"accent":null},
            "writer":{"display_name":"Lia","handle":"lia","bio":"","classic_author":null},
            "first_published_at":null,"last_chapter_published_at":null,"is_owner":false,"is_public":true,
            "chapters":[{"code":"abc12345","number":1,"title":"One","status":"published","published_at":null,
              "edited_at":null,"word_count":900,"layout":"a_layout_from_next_year"}],
            "labels":{"rating":"16_plus","is_fan_fiction":false,"is_parody":false,
              "deals_with_abuse_or_coercion":false,"content_note":"","ai_disclosure":"no_ai",
              "ai_undisclosed_labelled":false},
            "a_field_from_next_year":1}"""
        val answer = StoryRepository(FakeDatabaseCalls(json)).storyPage("lift")

        val page = assertIs<DataResult.Success<StoryPageAnswer>>(answer).value
        assertEquals("Under the Lift", page.title)
        assertEquals(StoryPageAnswer.Labels.Rating.V16_PLUS, page.labels.rating)
        // A layout this app has never heard of still opens the page.
        assertEquals("a_layout_from_next_year", page.chapters.single().layout)
        // Fields the database left out read as empty, not as a failure.
        assertEquals(emptyList(), page.editions)
        assertNull(page.stats)
    }

    @Test
    fun aChapterOpensWithItsText() = runTest {
        val reading = openChapter(chapterJson())
        assertEquals("Rain.", reading.chapter.body)
        assertEquals(ChapterLayoutFields.None, reading.chapter.readLayoutFields())
    }

    @Test
    fun aHiddenChapterIsNotFound() = runTest {
        val answer = StoryRepository(FakeDatabaseCalls("null")).chapter("lift", "abc12345")
        assertEquals(DataResult.Failure(DataProblem.NotFound), answer)
    }

    /** A story closed in some countries: the chapter comes only once [hasCountry], and [why] says which question gets a yes. */
    private class ClosedSomewhere(var hasCountry: Boolean, val comes: Boolean, val why: String? = null) : DatabaseCalls {
        val names = mutableListOf<String>()

        override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
            names += name
            val answer = if (name != "get_chapter") "${name == why}" else if (hasCountry) chapterJson() else "null"
            return DataResult.Success(DataJson.decodeFromString(result, answer))
        }

        override suspend fun freshCountry(): Boolean {
            hasCountry = comes
            return comes
        }
    }

    @Test
    fun anEmptyChapterIsAskedForOnceMoreWithAFreshCountry() = runTest {
        val database = ClosedSomewhere(hasCountry = false, comes = true)
        val answer = StoryRepository(database).chapter("lift", "abc12345")
        assertIs<ChapterReading.Open>(assertIs<DataResult.Success<ChapterReading>>(answer).value)
        assertEquals(listOf("get_chapter", "get_chapter"), database.names)
    }

    @Test
    fun aChapterThatOpensNeverWaitsForACountry() = runTest {
        val database = ClosedSomewhere(hasCountry = true, comes = false)
        StoryRepository(database).chapter("lift", "abc12345")
        assertEquals(listOf("get_chapter"), database.names)
    }

    @Test
    fun withoutACountryTheReaderCanTryAgain() = runTest {
        val database = ClosedSomewhere(hasCountry = false, comes = false, why = "story_needs_country")
        assertEquals(DataResult.Failure(DataProblem.ServerError), StoryRepository(database).chapter("lift", "abc12345"))
    }

    @Test
    fun aStoryClosedInTheReadersCountrySaysSo() = runTest {
        val database = ClosedSomewhere(hasCountry = false, comes = false, why = "story_unavailable_here")
        assertEquals(DataResult.Success(ChapterReading.NotInThisCountry), StoryRepository(database).chapter("lift", "abc12345"))
    }

    @Test
    fun aChapterThatTheAppsDoNotShowSaysSo() = runTest {
        val database = ClosedSomewhere(hasCountry = false, comes = false, why = "story_is_closed_in_app")
        assertEquals(DataResult.Failure(DataProblem.NotInTheApp), StoryRepository(database).chapter("lift", "abc12345"))
    }

    @Test
    fun aStoryThatTheAppsDoNotShowSaysSo() = runTest {
        val database = object : DatabaseCalls {
            override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> =
                DataResult.Success(DataJson.decodeFromString(result, if (name == "get_story_page") "null" else "true"))
        }
        assertEquals(DataResult.Failure(DataProblem.NotInTheApp), StoryRepository(database).storyPage("lift"))
    }

    @Test
    fun aChapterTheEditionLacksPointsAtTheOriginal() = runTest {
        val json = """{"missing_translation":true,$STORY,"number":5,"total":6,
            "original":{"slug":"liftul","language_code":"ro","code":"xyz12345","title":"Cinci"},
            "translated_through":4,"translator_name":null,"previous_number":4,"previous_code":"def12345"}"""
        val answer = StoryRepository(FakeDatabaseCalls(json)).chapter("lift", "xyz12345")

        val reading = assertIs<DataResult.Success<ChapterReading>>(answer).value
        val missing = assertIs<ChapterReading.NotTranslatedYet>(reading).answer
        assertEquals("liftul", missing.original.slug)
        assertEquals(4, missing.translatedThrough)
    }

    @Test
    fun anAnswerThisVersionCannotReadIsAProblemNotACrash() = runTest {
        val answer = StoryRepository(FakeDatabaseCalls("""{"id":"c1"}""")).chapter("lift", "abc12345")
        assertIs<DataResult.Failure>(answer)
    }

    @Test
    fun aRecipeReadsItsHeadingsAndIngredients() = runTest {
        val fields = ""","layout":"recipe","layout_fields":{"prep_minutes":20,
            "ingredients":[{"heading":"Dough"},{"quantity":2.5,"unit":"cups","item":"flour"}],
            "steps":[{"text":"Mix."}],"allergens":["gluten"]}"""
        val recipe = assertIs<ChapterLayoutFields.Recipe>(openChapter(chapterJson(fields)).chapter.readLayoutFields())

        assertEquals("Dough", recipe.fields.ingredients.first().heading)
        assertEquals("flour", recipe.fields.ingredients.last().item)
        assertEquals(listOf(RecipeFields.AllergensItem.GLUTEN), recipe.fields.allergens)
    }

    @Test
    fun aRecipeTeaserHasNoFieldsToDraw() = runTest {
        val fields = ""","layout":"recipe","layout_fields":null"""
        assertEquals(ChapterLayoutFields.None, openChapter(chapterJson(fields)).chapter.readLayoutFields())
    }

    @Test
    fun aRecipeWithAnUnknownAllergenAsksForANewerApp() = runTest {
        val fields = ""","layout":"recipe","layout_fields":{"allergens":["gluten","a_new_allergen"]}"""
        val layoutFields = openChapter(chapterJson(fields)).chapter.readLayoutFields()
        assertEquals(ChapterLayoutFields.NeedsNewerApp, layoutFields)
    }

    /** Opens a chapter from [json] and expects its text. */
    private suspend fun openChapter(json: String): ChapterReading.Open {
        val answer = StoryRepository(FakeDatabaseCalls(json)).chapter("lift", "abc12345")
        return assertIs<ChapterReading.Open>(assertIs<DataResult.Success<ChapterReading>>(answer).value)
    }
}
