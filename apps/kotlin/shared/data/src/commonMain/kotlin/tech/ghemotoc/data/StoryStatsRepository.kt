/*
 * Reads the numbers of Story stats (S1-E16-38; the website's src/features/story-stats/api/, PREMIUM-4)
 * and the line of followers under them (S1-E16-108).
 * Who calls it: the Story stats page in :shared:ui.
 * What it calls next: story_stats(), which holds every rule: only the writer's own stories, totals
 * only, "fewer than 5" instead of a small number, and the premium numbers for who has them; and
 * writer_followers_line(), with the same rule for small numbers.
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.core.database.StoryStatsRpc
import tech.ghemotoc.core.database.WriterFollowersLineRpc

/** What the database answers when there are numbers. */
private const val FOUND = "ok"

/** Reads the writer's own numbers. */
class StoryStatsRepository(private val calls: DatabaseCalls) {
    /**
     * The numbers of one story, or of every story of this writer.
     *
     * @param storySlug the story, or null for every story.
     * @return null when there is no such story among the ones this member writes.
     */
    suspend fun numbers(storySlug: String?, days: StatsDays): DataResult<StoryStats?> {
        // The generated Args leave a null out, but here null has a meaning, "every story", and the
        // function has no default for it, so this one sends its own JSON.
        val args = JsonObject(
            mapOf(
                "story_slug" to (storySlug?.let(::JsonPrimitive) ?: JsonNull),
                "first_day" to JsonPrimitive(days.first.written()),
                "last_day" to JsonPrimitive(days.last.written()),
            ),
        )
        return when (val answer = calls.call(StoryStatsRpc.NAME, args, JsonElement.serializer())) {
            is DataResult.Failure -> answer
            is DataResult.Success -> DataResult.Success(numbersIn(answer.value))
        }
    }

    /** The writer's own followers over time, oldest first. Every writer may read them. */
    suspend fun followers(range: FollowersRange): DataResult<List<FollowersPoint>> =
        calls.call(
            WriterFollowersLineRpc.NAME,
            WriterFollowersLineRpc.Args(range.days.toDouble()),
            WriterFollowersLineRpc.Args.serializer(),
            FollowersAnswer.serializer(),
        ).map { it.points }

    /** The numbers, or null for the answer without any, which has only its outcome. */
    private fun numbersIn(answer: JsonElement): StoryStats? {
        val outcome = (answer as? JsonObject)?.get("outcome")?.jsonPrimitive?.contentOrNull
        return if (outcome == FOUND) DataJson.decodeFromJsonElement(StoryStats.serializer(), answer) else null
    }
}
