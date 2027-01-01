/*
 * The writer's own details on character sheets, and a character's picture (S1-E16-41; the website's
 * src/features/atlas/api/characterDetails.ts and characters.ts).
 * Who calls it: the character's page, through GhemotocBackend.characterDetails.
 * What it calls next: the Atlas functions of the database, which hold every limit, and
 * PictureUploadRepository to send a picture.
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.database.AddCharacterDetailRpc
import tech.ghemotoc.core.database.RemoveCharacterPictureRpc
import tech.ghemotoc.core.database.RenameCharacterDetailGroupRpc
import tech.ghemotoc.core.database.SetCharacterPictureRpc
import tech.ghemotoc.core.database.UpdateCharacterFieldRpc
import tech.ghemotoc.core.database.UpdateStoryCharacterRpc

/** Where a detail stands: in one of the four ready-made groups, in one of the writer's own, or in neither. */
sealed interface DetailPlace {
    /** @property code the group's name in the database, such as "look_and_voice". */
    data class Sheet(val code: String) : DetailPlace

    /** @property name the name the writer gave the group. */
    data class Own(val name: String) : DetailPlace

    data object NoGroup : DetailPlace
}

/** The group this detail stands in. */
val OwnDetail.place: DetailPlace
    get() {
        val sheet = sheetGroup
        val own = ownGroup
        return if (sheet != null) DetailPlace.Sheet(sheet) else if (own != null) DetailPlace.Own(own) else DetailPlace.NoGroup
    }

/** Adds and changes details, and sends pictures. */
class CharacterDetailsRepository(private val calls: DatabaseCalls, private val uploads: PictureUploadRepository) {
    /** Adds a detail called [name] to every sheet of the story; a new own group starts with it. */
    suspend fun add(storySlug: String, name: String, place: DetailPlace): DataResult<Unit> {
        // The database tells "no group" by null, which the generated arguments can't hold.
        val args = JsonObject(
            mapOf(
                "story_slug" to JsonPrimitive(storySlug),
                "field_name" to JsonPrimitive(name),
                "sheet_group" to ((place as? DetailPlace.Sheet)?.let { JsonPrimitive(it.code) } ?: JsonNull),
                "own_group" to ((place as? DetailPlace.Own)?.let { JsonPrimitive(it.name) } ?: JsonNull),
            ),
        )
        return calls.change(AddCharacterDetailRpc.NAME, args, JsonObject.serializer())
    }

    /** Takes a detail off the sheets, or brings it back with what was written in it. */
    suspend fun setHidden(detailId: String, isHidden: Boolean): DataResult<Unit> {
        val args = UpdateCharacterFieldRpc.Args(JsonObject(mapOf("is_hidden" to JsonPrimitive(isHidden))), detailId)
        return calls.change(UpdateCharacterFieldRpc.NAME, args, UpdateCharacterFieldRpc.Args.serializer())
    }

    /** Renames one of the writer's own groups on every sheet of the story. */
    suspend fun renameGroup(storySlug: String, name: String, newName: String): DataResult<Unit> {
        val args = RenameCharacterDetailGroupRpc.Args(name, newName, storySlug)
        return calls.change(RenameCharacterDetailGroupRpc.NAME, args, RenameCharacterDetailGroupRpc.Args.serializer())
    }

    /**
     * Fills in lines of a sheet; the lines not named stay as they are.
     *
     * @param sheet the ready-made lines, by their name in the database.
     * @param own the writer's own details, by ID.
     */
    suspend fun fillIn(characterId: String, sheet: Map<String, String>, own: Map<String, String>): DataResult<Unit> =
        changeCharacter(characterId, mapOf("sheet" to textsOf(sheet), "custom" to textsOf(own)))

    /** Sends [picture] and puts it on the sheet in place of the one before. */
    suspend fun setPicture(storyId: String, characterId: String, picture: ReadyPicture): DataResult<Unit> =
        uploads.send(PicturePlace.Atlas, storyId, picture).then { sent ->
            val args = SetCharacterPictureRpc.Args(characterId, sent.id)
            calls.change(SetCharacterPictureRpc.NAME, args, SetCharacterPictureRpc.Args.serializer())
        }

    /** What the picture shows, for people who can't see it. */
    suspend fun describePicture(characterId: String, words: String): DataResult<Unit> =
        changeCharacter(characterId, mapOf("picture_alt" to JsonPrimitive(words)))

    /** Takes the picture and its words off the sheet. */
    suspend fun removePicture(characterId: String): DataResult<Unit> =
        calls.change(RemoveCharacterPictureRpc.NAME, RemoveCharacterPictureRpc.Args(characterId), RemoveCharacterPictureRpc.Args.serializer())

    private suspend fun changeCharacter(characterId: String, changes: Map<String, JsonElement>): DataResult<Unit> {
        val args = UpdateStoryCharacterRpc.Args(JsonObject(changes), characterId)
        return calls.change(UpdateStoryCharacterRpc.NAME, args, UpdateStoryCharacterRpc.Args.serializer())
    }

    private fun textsOf(lines: Map<String, String>) = JsonObject(lines.mapValues { JsonPrimitive(it.value) })
}
