/*
 * Changes what the writer already planned in their Story Atlas, and brings back what they just
 * deleted (S1-E16-113; src/features/atlas/api/characters.ts, storyline.ts and ideas.ts on the
 * website, S1-E17-14, S1-E17-20, S1-E17-28 and S1-E17-41).
 * Who calls it: the Atlas screens, through GhemotocBackend.atlasChanges.
 * What it calls next: the Atlas functions of the database, which answer only for the member's own
 * stories and hold every limit.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AddBibleSectionRpc
import tech.ghemotoc.core.database.ChangeCharacterRelationshipRpc
import tech.ghemotoc.core.database.DeleteBibleSectionRpc
import tech.ghemotoc.core.database.DeleteCharacterRelationshipRpc
import tech.ghemotoc.core.database.DeletePlanActRpc
import tech.ghemotoc.core.database.DeleteStoryEventRpc
import tech.ghemotoc.core.database.DeleteStoryIdeaRpc
import tech.ghemotoc.core.database.MoveBibleSectionRpc
import tech.ghemotoc.core.database.RenameBibleSectionRpc
import tech.ghemotoc.core.database.RenamePlanActRpc
import tech.ghemotoc.core.database.RestoreCharacterRelationshipRpc
import tech.ghemotoc.core.database.RestoreStoryEventRpc
import tech.ghemotoc.core.database.RestoreStoryIdeaRpc
import tech.ghemotoc.core.database.SetRelationshipColourRpc
import tech.ghemotoc.core.database.UpdateStoryEventRpc
import tech.ghemotoc.core.database.UpdateStoryIdeaRpc

/**
 * What the database handed back when something was deleted. It is only kept to give it back for
 * Undo, so the item returns with its ID, "Keep private" and the chapter it waits for.
 */
class RemovedItem internal constructor(internal val row: JsonElement)

/** Changes, deletes and brings back parts of the member's own Atlas. */
class AtlasChangeRepository(private val calls: DatabaseCalls) {
    /**
     * Says again how two characters are connected; "Keep private" and the chapter it waits for stay.
     *
     * @param changed the same two characters, in either order, with every label and the note: what is
     *   left out is emptied.
     */
    suspend fun changeRelationship(relationshipId: String, changed: NewRelationship): DataResult<Unit> {
        val args = ChangeCharacterRelationshipRpc.Args(
            cousinDegree = changed.cousinDegree?.toDouble(),
            cousinRemoved = changed.cousinRemoved?.toDouble(),
            customLabel = changed.customLabel,
            firstCharacterId = changed.from,
            note = changed.note,
            relationshipId = relationshipId,
            relationshipKind = changed.kind,
            reverseLabel = changed.reverseLabel,
        )
        return calls.change(ChangeCharacterRelationshipRpc.NAME, args, ChangeCharacterRelationshipRpc.Args.serializer())
    }

    /** Takes a relationship away. */
    suspend fun deleteRelationship(relationshipId: String): DataResult<RemovedItem> = remove(
        DeleteCharacterRelationshipRpc.NAME,
        DeleteCharacterRelationshipRpc.Args(relationshipId),
        DeleteCharacterRelationshipRpc.Args.serializer(),
        "relationship",
    )

    /** Puts a relationship back; the database refuses it when the same one was added meanwhile. */
    suspend fun restoreRelationship(removed: RemovedItem): DataResult<Unit> = calls.change(
        RestoreCharacterRelationshipRpc.NAME,
        RestoreCharacterRelationshipRpc.Args(removed.row),
        RestoreCharacterRelationshipRpc.Args.serializer(),
    )

    /** Gives a category of relationships, such as "family", one of the eight colors in this story. */
    suspend fun colorCategory(storySlug: String, category: String, swatch: String): DataResult<Unit> = calls.change(
        SetRelationshipColourRpc.NAME,
        SetRelationshipColourRpc.Args(category, swatch, storySlug),
        SetRelationshipColourRpc.Args.serializer(),
    )

    /** Saves every field of an event. */
    suspend fun changeEvent(event: StoryEvent): DataResult<Unit> {
        val changes = JsonObject(
            mapOf(
                "title" to JsonPrimitive(event.title),
                "display_date" to JsonPrimitive(event.displayDate),
                "sort_value" to JsonPrimitive(event.sortValue),
                "description" to JsonPrimitive(event.description),
            ),
        )
        return calls.change(UpdateStoryEventRpc.NAME, UpdateStoryEventRpc.Args(changes, event.id), UpdateStoryEventRpc.Args.serializer())
    }

    /** Takes an event off the timeline. */
    suspend fun deleteEvent(eventId: String): DataResult<RemovedItem> =
        remove(DeleteStoryEventRpc.NAME, DeleteStoryEventRpc.Args(eventId), DeleteStoryEventRpc.Args.serializer(), "event")

    /** Puts an event back. */
    suspend fun restoreEvent(storySlug: String, removed: RemovedItem): DataResult<Unit> =
        calls.change(RestoreStoryEventRpc.NAME, RestoreStoryEventRpc.Args(removed.row, storySlug), RestoreStoryEventRpc.Args.serializer())

    /** Gives an act another name; the hint "name_taken" says that another act has it. */
    suspend fun renameAct(storySlug: String, actId: String, name: String): DataResult<Unit> =
        calls.change(RenamePlanActRpc.NAME, RenamePlanActRpc.Args(actId, name, storySlug), RenamePlanActRpc.Args.serializer())

    /** Deletes an act. Its chapters stay in the book, in no act. Nothing brings the act back. */
    suspend fun deleteAct(storySlug: String, actId: String): DataResult<Unit> =
        calls.change(DeletePlanActRpc.NAME, DeletePlanActRpc.Args(actId, storySlug), DeletePlanActRpc.Args.serializer())

    /** Saves a note's words, what came of it and its kind. Whether it is done stays as it was. */
    suspend fun changeNote(note: StoryNote): DataResult<Unit> {
        val changes = JsonObject(
            mapOf("body" to JsonPrimitive(note.body), "outcome" to JsonPrimitive(note.outcome), "kind" to JsonPrimitive(note.kind)),
        )
        return calls.change(UpdateStoryIdeaRpc.NAME, UpdateStoryIdeaRpc.Args(changes, note.id), UpdateStoryIdeaRpc.Args.serializer())
    }

    /** Takes a note away. */
    suspend fun deleteNote(noteId: String): DataResult<RemovedItem> =
        remove(DeleteStoryIdeaRpc.NAME, DeleteStoryIdeaRpc.Args(noteId), DeleteStoryIdeaRpc.Args.serializer(), "idea")

    /** Puts a note back. */
    suspend fun restoreNote(storySlug: String, removed: RemovedItem): DataResult<Unit> =
        calls.change(RestoreStoryIdeaRpc.NAME, RestoreStoryIdeaRpc.Args(removed.row, storySlug), RestoreStoryIdeaRpc.Args.serializer())

    /** Adds a section of the writer's own at the end of the story world. */
    suspend fun addSection(storySlug: String, name: String): DataResult<Unit> =
        calls.change(AddBibleSectionRpc.NAME, AddBibleSectionRpc.Args(name, storySlug), AddBibleSectionRpc.Args.serializer())

    /** Renames a section. An empty [name] gives a ready-made section its own name back. */
    suspend fun renameSection(sectionId: String, name: String): DataResult<Unit> =
        calls.change(RenameBibleSectionRpc.NAME, RenameBibleSectionRpc.Args(sectionId, name), RenameBibleSectionRpc.Args.serializer())

    /** Puts a section at [position], counted from 1; the others make room. */
    suspend fun moveSection(sectionId: String, position: Int): DataResult<Unit> =
        calls.change(MoveBibleSectionRpc.NAME, MoveBibleSectionRpc.Args(position.toDouble(), sectionId), MoveBibleSectionRpc.Args.serializer())

    /** Deletes an empty section; the hint "not_empty" says that it holds entries. Nothing brings it back. */
    suspend fun deleteSection(sectionId: String): DataResult<Unit> =
        calls.change(DeleteBibleSectionRpc.NAME, DeleteBibleSectionRpc.Args(sectionId), DeleteBibleSectionRpc.Args.serializer())

    /** Deletes with [name] and keeps the row that the answer holds under [key]. */
    private suspend fun <A> remove(name: String, args: A, argsSerializer: KSerializer<A>, key: String): DataResult<RemovedItem> =
        calls.ask(name, args, argsSerializer, JsonObject.serializer()).map { RemovedItem(it[key] ?: JsonNull) }
}
