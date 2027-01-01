/*
 * The marketing notes of a story, which only its writer sees (S1-E16-41; the website's
 * src/features/atlas/api/marketing.ts, S1-E17-29).
 * Who calls it: the Marketing page of the Atlas, through GhemotocBackend.marketing.
 * What it calls next: the Atlas functions of the database, which hold every limit.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AddMarketingDetailRpc
import tech.ghemotoc.core.database.DeleteMarketingDetailRpc
import tech.ghemotoc.core.database.StoryMarketingRpc
import tech.ghemotoc.core.database.UpdateMarketingDetailRpc
import tech.ghemotoc.core.database.UpdateStoryMarketingRpc

/** A note under a name the writer chose. */
@Serializable
data class MarketingDetail(val id: String, val name: String, val text: String = "")

/** The notes. @property notes the ready-made ones, by their name in the database. */
@Serializable
data class MarketingNotes(
    val notes: Map<String, String> = emptyMap(),
    @SerialName("own_details") val ownDetails: List<MarketingDetail> = emptyList(),
)

/** Reads and changes marketing notes. */
class MarketingRepository(private val calls: DatabaseCalls) {
    /** The notes of the member's own story. */
    suspend fun notes(storySlug: String): DataResult<MarketingNotes> =
        calls.ask(StoryMarketingRpc.NAME, StoryMarketingRpc.Args(storySlug), StoryMarketingRpc.Args.serializer(), MarketingNotes.serializer())

    /** Writes [text] in the ready-made note called [note]. */
    suspend fun write(storySlug: String, note: String, text: String): DataResult<Unit> {
        val args = UpdateStoryMarketingRpc.Args(JsonObject(mapOf(note to JsonPrimitive(text))), storySlug)
        return calls.change(UpdateStoryMarketingRpc.NAME, args, UpdateStoryMarketingRpc.Args.serializer())
    }

    /** Adds an empty note called [name]. */
    suspend fun addDetail(storySlug: String, name: String): DataResult<Unit> =
        calls.change(AddMarketingDetailRpc.NAME, AddMarketingDetailRpc.Args(name, storySlug), AddMarketingDetailRpc.Args.serializer())

    /** Saves the name and the text of one of the writer's own notes. */
    suspend fun saveDetail(storySlug: String, detail: MarketingDetail): DataResult<Unit> {
        val changes = JsonObject(mapOf("name" to JsonPrimitive(detail.name), "text" to JsonPrimitive(detail.text)))
        val args = UpdateMarketingDetailRpc.Args(changes, detail.id, storySlug)
        return calls.change(UpdateMarketingDetailRpc.NAME, args, UpdateMarketingDetailRpc.Args.serializer())
    }

    /** Deletes one of the writer's own notes for good. */
    suspend fun deleteDetail(storySlug: String, detailId: String): DataResult<Unit> {
        val args = DeleteMarketingDetailRpc.Args(detailId, storySlug)
        return calls.change(DeleteMarketingDetailRpc.NAME, args, DeleteMarketingDetailRpc.Args.serializer())
    }
}
