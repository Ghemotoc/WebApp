/*
 * Stories and a stand-in database for the story screens' tests (APPS-HUB-2).
 * Who calls it: StoryRulesTest, StoryGateTest, StoryPageRepositoryTest and StoryPageLoaderTest.
 */
package tech.ghemotoc.android.story

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.api.HistoricalDocumentAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.ui.story.StoryFollow
import tech.ghemotoc.ui.story.StoryLibrary
import tech.ghemotoc.ui.story.StoryPageContent

/** A story as the database sends it; [more] adds or replaces fields. */
fun storyPageJson(more: String = ""): String =
    """{"id":"id-salt","slug":"salt","title":"The Salt Mine Choir","blurb":"A choir sings underground.",
    "language_code":"en","category_slug":"fiction","tags":["choir"],"completion_status":"ongoing",
    "comments_enabled":true,"cover":{"kind":"automatic"},
    "writer":{"display_name":"inkwolf","handle":"inkwolf","bio":""},
    "first_published_at":"2025-11-02T10:00:00+00:00","is_owner":false,"is_public":true,
    "chapters":[${(1..5).joinToString(",") { chapterJson(it) }}],
    "labels":{"rating":"13_plus","is_fan_fiction":false,"is_parody":false,"deals_with_abuse_or_coercion":false,
    "content_note":"","ai_disclosure":"no_ai","ai_undisclosed_labelled":false}$more}"""

/** Chapter [number], published, with 1,000 words. */
private fun chapterJson(number: Int): String =
    """{"code":"c-$number","number":$number,"title":"Part $number","status":"published","word_count":1000,
    "published_at":"2026-12-1${number}T10:00:00+00:00"}"""

/** The story as the app reads it. */
fun storyPage(): StoryPageAnswer = DataJson.decodeFromString(StoryPageAnswer.serializer(), storyPageJson())

/** The story with chapter [number] changed. */
fun StoryPageAnswer.withChapter(number: Int, edit: (StoryPageChapterAnswer) -> StoryPageChapterAnswer): StoryPageAnswer =
    copy(chapters = chapters.map { if (it.number == number) edit(it) else it })

/** A historical document, with the words in English only. */
val historicalDocument = HistoricalDocumentAnswer(
    kind = "historical_document",
    textVersion = "2026-12-19",
    year = 1895,
    views = mapOf("en" to "It argues for a state."),
)

/** The page a member sees, with nothing read yet. */
fun memberPage(story: StoryPageAnswer = storyPage(), library: StoryLibrary? = StoryLibrary()) =
    StoryPageContent(story, isMember = true, library, StoryFollow(), gate = null)

/** Answers each function by name; change [answers] or [problems] to change the next answer. */
class FakeStoryDatabase : DatabaseCalls {
    val answers = mutableMapOf(
        "get_story_page" to storyPageJson(),
        "story_library_state" to """{"shelf":"reading","place":{"chapter_code":"c-2","percent":40,"kind_number":2}}""",
        "story_follow_state" to """{"following":false,"follower_count":3}""",
        "story_like_state" to """{"liked":false,"like_count":12}""",
        "story_missing_parts" to "[]",
        "story_series_line" to """{"seriesSlug":"under-slanic","seriesName":"Under Slănic","bookNumber":2}""",
        "like_story" to """{"liked":true,"like_count":13}""",
        "follow_story" to """{"following":true,"follower_count":4}""",
        "set_library_shelf" to """{"shelf":"finished"}""",
        "confirm_mature_content" to "null",
        "confirm_historical_document" to "null",
        "story_needs_country" to "false",
        "story_unavailable_here" to "false",
        "story_has_copied_work_note" to "false",
        "story_is_closed_in_app" to "false",
    )
    val problems = mutableMapOf<String, DataProblem>()

    /** The functions called, in order, with what was sent. */
    val asked = mutableListOf<Pair<String, JsonObject?>>()

    /** The names of the functions called. */
    val askedNames: List<String> get() = asked.map { it.first }

    @Suppress("UNCHECKED_CAST")
    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        asked.add(name to args)
        problems[name]?.let { return DataResult.Failure(it) }
        // A function that answers nothing is read as Unit, whatever the text says; one that answers
        // any JSON can also answer null.
        val text = answers.getValue(name)
        val takesNull = result.descriptor.isNullable || result.descriptor == JsonElement.serializer().descriptor
        if (text == "null" && !takesNull) return DataResult.Success(Unit as R)
        return DataResult.Success(DataJson.decodeFromString(result, text))
    }
}
