/*
 * The member's own Story Atlas: characters, the story world, the storyline and the notes
 * (S1-E16-28; src/features/atlas/api/ on the website).
 * Who calls it: the Atlas screens, through GhemotocBackend.atlas.
 * What it calls next: the Atlas functions of the database, which answer only for the member's own
 * stories and hold every limit. What readers see is also decided there, never in the app.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AddCharacterRelationshipRpc
import tech.ghemotoc.core.database.AddPlanActRpc
import tech.ghemotoc.core.database.AddStoryEventRpc
import tech.ghemotoc.core.database.AddStoryIdeaRpc
import tech.ghemotoc.core.database.AtlasSectionCountsRpc
import tech.ghemotoc.core.database.CreateBibleEntryRpc
import tech.ghemotoc.core.database.CreateStoryCharacterRpc
import tech.ghemotoc.core.database.DeleteBibleEntryRpc
import tech.ghemotoc.core.database.DeleteCharacterRelationshipRpc
import tech.ghemotoc.core.database.DeleteStoryCharacterRpc
import tech.ghemotoc.core.database.DeleteStoryEventRpc
import tech.ghemotoc.core.database.PreviewStoryPlanRpc
import tech.ghemotoc.core.database.SearchStoryRpc
import tech.ghemotoc.core.database.SetPlanItemPrivacyRpc
import tech.ghemotoc.core.database.StoryBibleRpc
import tech.ghemotoc.core.database.StoryCastRpc
import tech.ghemotoc.core.database.StoryIdeasRpc
import tech.ghemotoc.core.database.StoryPlanVisibilityRpc
import tech.ghemotoc.core.database.StoryStorylineRpc
import tech.ghemotoc.core.database.UpdateBibleEntryRpc
import tech.ghemotoc.core.database.UpdateStoryCharacterRpc
import tech.ghemotoc.core.database.UpdateStoryIdeaRpc

/** The kinds of place that can name an entry on its page; a scene or a note has no page here. */
private val mentionKinds = setOf("character", "entry", "chapter")

/** The whole Atlas, for its first page. @property shared what readers see of it, or null while nothing is shared. */
data class AtlasOverview(
    val counts: AtlasCounts,
    val cast: AtlasCast,
    val world: AtlasWorld,
    val storyline: Storyline,
    val shared: SharedWorld? = null,
)

/** A relationship about to be added. @property from and [to] the characters' IDs. */
data class NewRelationship(
    val from: String,
    val to: String,
    val kind: String,
    val customLabel: String = "",
    val cousinDegree: Int? = null,
    val cousinRemoved: Int? = null,
)

/** Whether one item is kept back from readers. */
@Serializable
private data class ItemVisibility(@SerialName("is_private") val isPrivate: Boolean = false)

@Serializable
private data class VisibilityAnswer(val items: Map<String, ItemVisibility> = emptyMap())

@Serializable
private data class SearchAnswer(val results: List<Mention> = emptyList())

/** Reads and changes the member's own Atlas. */
class AtlasRepository(private val calls: DatabaseCalls) {
    /** Everything the first page counts, read at the same time; one problem is the page's problem. */
    suspend fun overview(storySlug: String): DataResult<AtlasOverview> = coroutineScope {
        val counts = async { counts(storySlug) }
        val cast = async { cast(storySlug) }
        val world = async { world(storySlug) }
        val storyline = async { storyline(storySlug) }
        counts.await().then { parts ->
            cast.await().then { people ->
                world.await().then { places ->
                    storyline.await().then { order ->
                        seenByReaders(storySlug, parts).map { AtlasOverview(parts, people, places, order, it) }
                    }
                }
            }
        }
    }

    /** What this story uses and how much of it readers see. */
    suspend fun counts(storySlug: String): DataResult<AtlasCounts> =
        calls.ask(AtlasSectionCountsRpc.NAME, AtlasSectionCountsRpc.Args(storySlug), AtlasSectionCountsRpc.Args.serializer(), AtlasCounts.serializer())

    /** The Atlas as readers get it, or null while no part is shared. */
    private suspend fun seenByReaders(storySlug: String, counts: AtlasCounts): DataResult<SharedWorld?> {
        if (counts.readers == 0) return DataResult.Success(null)
        val args = PreviewStoryPlanRpc.Args(storySlug)
        return calls.ask(PreviewStoryPlanRpc.NAME, args, PreviewStoryPlanRpc.Args.serializer(), SharedWorld.serializer())
    }

    /** The characters and how they are connected. */
    suspend fun cast(storySlug: String): DataResult<AtlasCast> =
        calls.ask(StoryCastRpc.NAME, StoryCastRpc.Args(storySlug), StoryCastRpc.Args.serializer(), AtlasCast.serializer())

    /** The story world. */
    suspend fun world(storySlug: String): DataResult<AtlasWorld> =
        calls.ask(StoryBibleRpc.NAME, StoryBibleRpc.Args(storySlug), StoryBibleRpc.Args.serializer(), AtlasWorld.serializer())

    /** The acts, chapters and events. */
    suspend fun storyline(storySlug: String): DataResult<Storyline> =
        calls.ask(StoryStorylineRpc.NAME, StoryStorylineRpc.Args(storySlug), StoryStorylineRpc.Args.serializer(), Storyline.serializer())

    /** The questions, ideas, to-dos and decisions. */
    suspend fun notes(storySlug: String): DataResult<StoryNotes> =
        calls.ask(StoryIdeasRpc.NAME, StoryIdeasRpc.Args(storySlug), StoryIdeasRpc.Args.serializer(), StoryNotes.serializer())

    /** The IDs of the characters and entries kept back from readers. */
    suspend fun keptPrivate(storySlug: String): DataResult<Set<String>> =
        calls.ask(
            StoryPlanVisibilityRpc.NAME,
            StoryPlanVisibilityRpc.Args(storySlug),
            StoryPlanVisibilityRpc.Args.serializer(),
            VisibilityAnswer.serializer(),
        ).map { answer -> answer.items.filterValues { it.isPrivate }.keys }

    /** The characters, entries and chapters that link to the entry called [title], written [[title]]. */
    suspend fun mentionsOf(storySlug: String, entryId: String, title: String): DataResult<List<Mention>> =
        calls.ask(
            SearchStoryRpc.NAME,
            SearchStoryRpc.Args(query = "[[$title]]", storySlug = storySlug),
            SearchStoryRpc.Args.serializer(),
            SearchAnswer.serializer(),
        ).map { answer -> answer.results.filter { it.kind in mentionKinds && it.ref != entryId }.distinctBy { it.kind to it.ref } }

    /** Adds a character; its ID. */
    suspend fun addCharacter(storySlug: String, name: String, role: String): DataResult<String> =
        calls.make(CreateStoryCharacterRpc.NAME, CreateStoryCharacterRpc.Args(name, role, storySlug), CreateStoryCharacterRpc.Args.serializer())

    /** Renames a character. */
    suspend fun renameCharacter(characterId: String, name: String): DataResult<Unit> =
        changeCharacter(characterId, JsonObject(mapOf("name" to JsonPrimitive(name))))

    /** Fills in lines of a character's sheet; the lines not named stay as they are. */
    suspend fun changeSheet(characterId: String, lines: Map<String, String>): DataResult<Unit> =
        changeCharacter(characterId, JsonObject(mapOf("sheet" to JsonObject(lines.mapValues { JsonPrimitive(it.value) }))))

    private suspend fun changeCharacter(characterId: String, changes: JsonObject): DataResult<Unit> =
        calls.change(UpdateStoryCharacterRpc.NAME, UpdateStoryCharacterRpc.Args(changes, characterId), UpdateStoryCharacterRpc.Args.serializer())

    /** Deletes a character and their relationships. Nothing brings them back. */
    suspend fun deleteCharacter(characterId: String): DataResult<Unit> =
        calls.change(DeleteStoryCharacterRpc.NAME, DeleteStoryCharacterRpc.Args(characterId), DeleteStoryCharacterRpc.Args.serializer())

    /** Connects two characters. */
    suspend fun addRelationship(new: NewRelationship): DataResult<Unit> {
        val args = AddCharacterRelationshipRpc.Args(
            cousinDegree = new.cousinDegree?.toDouble(),
            cousinRemoved = new.cousinRemoved?.toDouble(),
            customLabel = new.customLabel,
            fromCharacterId = new.from,
            note = "",
            relationshipKind = new.kind,
            toCharacterId = new.to,
        )
        return calls.change(AddCharacterRelationshipRpc.NAME, args, AddCharacterRelationshipRpc.Args.serializer())
    }

    /** Takes a relationship away. */
    suspend fun deleteRelationship(relationshipId: String): DataResult<Unit> =
        calls.change(
            DeleteCharacterRelationshipRpc.NAME,
            DeleteCharacterRelationshipRpc.Args(relationshipId),
            DeleteCharacterRelationshipRpc.Args.serializer(),
        )

    /** Adds an entry to a section; its ID. */
    suspend fun addEntry(sectionId: String, title: String): DataResult<String> =
        calls.make(CreateBibleEntryRpc.NAME, CreateBibleEntryRpc.Args(title, sectionId), CreateBibleEntryRpc.Args.serializer())

    /** Saves an entry's title, text and tags. */
    suspend fun saveEntry(entryId: String, title: String, body: String, tags: List<String>): DataResult<Unit> {
        val changes = JsonObject(
            mapOf("title" to JsonPrimitive(title), "body" to JsonPrimitive(body), "tags" to JsonArray(tags.map(::JsonPrimitive))),
        )
        return calls.change(UpdateBibleEntryRpc.NAME, UpdateBibleEntryRpc.Args(changes, entryId), UpdateBibleEntryRpc.Args.serializer())
    }

    /** Deletes an entry. Nothing brings it back. */
    suspend fun deleteEntry(entryId: String): DataResult<Unit> =
        calls.change(DeleteBibleEntryRpc.NAME, DeleteBibleEntryRpc.Args(entryId), DeleteBibleEntryRpc.Args.serializer())

    /** Adds an act at the end. */
    suspend fun addAct(storySlug: String, name: String): DataResult<Unit> =
        calls.change(AddPlanActRpc.NAME, AddPlanActRpc.Args(name, storySlug), AddPlanActRpc.Args.serializer())

    /** Adds an event to the timeline. The ID in [event] is the database's to give, so it isn't sent. */
    suspend fun addEvent(storySlug: String, event: StoryEvent): DataResult<Unit> {
        val args = AddStoryEventRpc.Args(event.description, event.displayDate, event.title, event.sortValue, storySlug)
        return calls.change(AddStoryEventRpc.NAME, args, AddStoryEventRpc.Args.serializer())
    }

    /** Deletes an event. */
    suspend fun deleteEvent(eventId: String): DataResult<Unit> =
        calls.change(DeleteStoryEventRpc.NAME, DeleteStoryEventRpc.Args(eventId), DeleteStoryEventRpc.Args.serializer())

    /** Adds a note; its ID. */
    suspend fun addNote(storySlug: String, kind: String, body: String): DataResult<String> =
        calls.make(AddStoryIdeaRpc.NAME, AddStoryIdeaRpc.Args(body, kind, storySlug), AddStoryIdeaRpc.Args.serializer())

    /** Ticks a note off, or opens it again. */
    suspend fun tickNote(noteId: String, isDone: Boolean): DataResult<Unit> {
        val changes = JsonObject(mapOf("is_done" to JsonPrimitive(isDone)))
        return calls.change(UpdateStoryIdeaRpc.NAME, UpdateStoryIdeaRpc.Args(changes, noteId), UpdateStoryIdeaRpc.Args.serializer())
    }

    /** Keeps a character or an entry back from readers, or lets them see it. */
    suspend fun setKeptPrivate(itemId: String, isPrivate: Boolean): DataResult<Unit> =
        calls.change(SetPlanItemPrivacyRpc.NAME, SetPlanItemPrivacyRpc.Args(itemId, isPrivate), SetPlanItemPrivacyRpc.Args.serializer())
}
