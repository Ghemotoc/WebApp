/*
 * The member's own series: books in order that share one Atlas (S1-E16-28;
 * src/features/atlas/api/series.ts and seriesJoin.ts on the website).
 * Who calls it: the Series pages, through GhemotocBackend.series.
 * What it calls next: the series functions of the database, which check that the stories are the
 * member's own, that each is in one series only, and whether the account may make a series.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AddSeriesStoryRpc
import tech.ghemotoc.core.database.ApplySeriesJoinRpc
import tech.ghemotoc.core.database.CreateSeriesRpc
import tech.ghemotoc.core.database.DeleteSeriesRpc
import tech.ghemotoc.core.database.MoveSeriesBookRpc
import tech.ghemotoc.core.database.MySeriesRpc
import tech.ghemotoc.core.database.RemoveSeriesStoryRpc
import tech.ghemotoc.core.database.RenameSeriesRpc
import tech.ghemotoc.core.database.SeriesJoinChoicesRpc

/** Which way a book moves, as move_series_book() names it. */
private const val EARLIER = "earlier"
private const val LATER = "later"

/** One book of a series. */
@Serializable
data class SeriesBook(val storyId: String, val slug: String, val title: String)

/** One of the member's series. @property books in order. */
@Serializable
data class MySeries(val slug: String, val name: String, val books: List<SeriesBook> = emptyList())

/** A story's ID beside its address: the series functions take the ID, the rest of the app the address. */
@Serializable
private data class StoryIdRow(
    val id: String,
    val slug: String,
    @SerialName("deleted_at") val deletedAt: String? = null,
)

/** Reads and changes the member's own series. */
class SeriesRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /** Every series of the member. */
    suspend fun mine(): DataResult<List<MySeries>> =
        calls.call(MySeriesRpc.NAME, null, ListSerializer(MySeries.serializer()))

    /** The IDs of the member's stories by their address. */
    suspend fun storyIds(): DataResult<Map<String, String>> =
        tables.rows("stories", "id,slug,deleted_at", StoryIdRow.serializer())
            .map { rows -> rows.filter { it.deletedAt == null }.associate { it.slug to it.id } }

    /** Makes a series of [storyIds], in that order; its address. */
    suspend fun make(name: String, storyIds: List<String>): DataResult<String> =
        calls.call(CreateSeriesRpc.NAME, CreateSeriesRpc.Args(name, storyIds), CreateSeriesRpc.Args.serializer(), CreateSeriesRpc.result)

    /** Gives the series another name; its address stays. */
    suspend fun rename(seriesSlug: String, name: String): DataResult<Unit> =
        calls.call(RenameSeriesRpc.NAME, RenameSeriesRpc.Args(name, seriesSlug), RenameSeriesRpc.Args.serializer(), RenameSeriesRpc.result)

    /** Deletes the series; its books stay as separate stories, each with its own Atlas (S1-E16-41). */
    suspend fun delete(seriesSlug: String): DataResult<Unit> =
        calls.call(DeleteSeriesRpc.NAME, DeleteSeriesRpc.Args(seriesSlug), DeleteSeriesRpc.Args.serializer(), DeleteSeriesRpc.result)

    /** Adds a book at the end. */
    suspend fun addBook(seriesSlug: String, storyId: String): DataResult<Unit> =
        calls.call(AddSeriesStoryRpc.NAME, AddSeriesStoryRpc.Args(seriesSlug, storyId), AddSeriesStoryRpc.Args.serializer(), AddSeriesStoryRpc.result)

    /** Takes a book out; it keeps its own Atlas. */
    suspend fun removeBook(seriesSlug: String, storyId: String): DataResult<Unit> =
        calls.call(
            RemoveSeriesStoryRpc.NAME,
            RemoveSeriesStoryRpc.Args(seriesSlug, storyId),
            RemoveSeriesStoryRpc.Args.serializer(),
            RemoveSeriesStoryRpc.result,
        )

    /** Moves a book one place. */
    suspend fun moveBook(seriesSlug: String, storyId: String, isEarlier: Boolean): DataResult<Unit> {
        val args = MoveSeriesBookRpc.Args(if (isEarlier) EARLIER else LATER, seriesSlug, storyId)
        return calls.call(MoveSeriesBookRpc.NAME, args, MoveSeriesBookRpc.Args.serializer(), MoveSeriesBookRpc.result)
    }

    /** What a book of the series brings: items with the same name as the series', then its other items. */
    suspend fun joinChoices(seriesSlug: String, storySlug: String): DataResult<SeriesJoin> =
        calls.ask(
            SeriesJoinChoicesRpc.NAME,
            SeriesJoinChoicesRpc.Args(seriesSlug, storySlug),
            SeriesJoinChoicesRpc.Args.serializer(),
            SeriesJoin.serializer(),
        )

    /** Carries out the writer's choices, all of them or none. */
    suspend fun join(seriesSlug: String, storySlug: String, choices: SeriesChoices): DataResult<Unit> =
        calls.change(
            ApplySeriesJoinRpc.NAME,
            ApplySeriesJoinRpc.Args(choices.toJson(), seriesSlug, storySlug),
            ApplySeriesJoinRpc.Args.serializer(),
        )
}

/** The choices as apply_series_join() takes them. */
private fun SeriesChoices.toJson(): JsonElement =
    JsonObject(mapOf("same_name" to JsonArray(pairs.map { it.toJson() }), "items" to JsonArray(others.map { it.toJson() })))

private fun PairAnswer.toJson(): JsonObject {
    val common = mapOf("kind" to pair.kind, "book_id" to pair.bookItem.id, "series_id" to pair.seriesItem.id)
        .mapValues { JsonPrimitive(it.value) }
    val choice: Map<String, JsonElement> = when (this) {
        is PairAnswer.Merge -> mapOf(
            "choice" to JsonPrimitive("merge"),
            "picks" to JsonObject(mergePicks(linesOf(pair), bookPicks).associateWith { JsonPrimitive("book") }),
        )
        is PairAnswer.KeepBoth -> mapOf("choice" to JsonPrimitive("keep_both"), "new_name" to JsonPrimitive(newName))
        is PairAnswer.UseSeries -> mapOf("choice" to JsonPrimitive("use_series"), "idea_body" to JsonPrimitive(noteText))
    }
    return JsonObject(common + choice)
}

private fun OtherAnswer.toJson(): JsonObject = JsonObject(
    mapOf("kind" to item.kind, "id" to item.id, "choice" to if (isMoving) "move" else "keep").mapValues { JsonPrimitive(it.value) },
)
