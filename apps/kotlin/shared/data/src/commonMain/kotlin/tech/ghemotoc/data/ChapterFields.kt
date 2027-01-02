/*
 * Reads and writes the fields of a chapter that is a recipe or a how-to, while it is written
 * (S1-E16-44; the website's useRecipeFields.ts and useHowToFields.ts).
 * Who calls it: WritingRepository, ChapterHistoryRepository and ChapterShaper for the stored
 * fields; the pages in :shared:ui (ui/recipes) for the draft.
 * What it calls next: LayoutDrafts.kt in :shared:core.
 *
 * Readers' pages use ChapterLayoutFields.kt instead. This file is stricter: a writer's page saves
 * what it read, so a field it doesn't know must stop it, or the next save would throw it away.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.doubleOrNull
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.LayoutDraft
import tech.ghemotoc.core.rules.RecipeDraft

/** What the two layouts made of fields are called in the database. */
const val RECIPE_LAYOUT = "recipe"
const val HOW_TO_LAYOUT = "how_to"

/** Refuses a field this app doesn't know. */
private val StrictJson = Json {
    ignoreUnknownKeys = false
    explicitNulls = false
}

/** True for a layout whose words are in fields instead of one text. */
fun isFieldLayout(layout: String): Boolean = layout == RECIPE_LAYOUT || layout == HOW_TO_LAYOUT

/**
 * The stored fields of a chapter.
 *
 * @property fields what the chapter's layout keeps, empty when nothing is filled in; null for a
 *   layout without fields.
 * @property isReadable false when a newer version of the website keeps something this app doesn't
 *   know, so only the website may change the chapter.
 */
internal class StoredFields(val fields: JsonObject?, val isReadable: Boolean = true)

/** Reads [stored] for a chapter in [layout]. */
internal fun readStoredFields(layout: String, stored: JsonElement?): StoredFields {
    if (!isFieldLayout(layout)) return StoredFields(null)
    if (stored == null || stored is JsonNull) return StoredFields(JsonObject(emptyMap()))
    val own = strictly(layout, stored)
    if (own != null) return StoredFields(fieldsOf(own))
    // The other layout's fields are what a switch left behind: the chapter's text has their words.
    val other = if (layout == RECIPE_LAYOUT) HOW_TO_LAYOUT else RECIPE_LAYOUT
    return StoredFields(JsonObject(emptyMap()), isReadable = strictly(other, stored) != null)
}

private fun strictly(layout: String, stored: JsonElement): LayoutDraft? =
    if (layout == RECIPE_LAYOUT) {
        readOrNull { RecipeDraft.of(StrictJson.decodeFromJsonElement(RecipeFields.serializer(), stored)) }
    } else {
        readOrNull { HowToDraft.of(StrictJson.decodeFromJsonElement(HowToFields.serializer(), stored)) }
    }

/** The recipe or how-to in [fields]; null for another layout. */
fun draftOf(layout: String, fields: JsonObject?): LayoutDraft? =
    if (isFieldLayout(layout)) strictly(layout, fields ?: JsonObject(emptyMap())) else null

/** The draft as it is stored, always written the same way, so two drafts can be compared. */
fun fieldsOf(draft: LayoutDraft): JsonObject = when (draft) {
    is RecipeDraft -> encoded(RecipeFields.serializer(), draft.toFields())
    is HowToDraft -> encoded(HowToFields.serializer(), draft.toFields())
}

/** The fields that are picked or measured, or name a picture: not written words. */
private val notWritten = setOf("unit", "difficulty", "allergens", "diet", "picture")

/**
 * Every text the writer typed in the fields, one to a line, without the headings the chapter's own
 * text adds (S1-E16-82; the website's writtenInBoxes.ts). The writing timer counts its words.
 */
fun writtenInFields(part: JsonElement): String = when (part) {
    is JsonPrimitive -> if (part.isString) part.content else ""
    is JsonArray -> linesOf(part)
    is JsonObject -> linesOf(part.filterKeys { it !in notWritten }.values)
}

private fun linesOf(parts: Collection<JsonElement>): String =
    parts.map(::writtenInFields).filter { it.isNotEmpty() }.joinToString("\n")

private fun <T> encoded(serializer: KSerializer<T>, fields: T): JsonObject =
    withWholeNumbers(StrictJson.encodeToJsonElement(serializer, fields)) as JsonObject

/** "4" where Kotlin writes "4.0", as the website does. */
private fun withWholeNumbers(value: JsonElement): JsonElement = when (value) {
    is JsonObject -> JsonObject(value.mapValues { withWholeNumbers(it.value) })
    is JsonArray -> JsonArray(value.map { withWholeNumbers(it) })
    is JsonPrimitive -> {
        val number = if (value.isString) null else value.doubleOrNull
        if (number != null && number == number.toLong().toDouble()) JsonPrimitive(number.toLong()) else value
    }
}
