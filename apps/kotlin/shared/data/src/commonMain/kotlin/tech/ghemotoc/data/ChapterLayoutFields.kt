/*
 * Reads a chapter's own fields when it is laid out as a recipe or a how-to (APPS-3b; COOK-1).
 * Who calls it: the reader screens that draw the recipe and how-to pages.
 * What it calls next: the generated RecipeFields and HowToFields (src/schemas/layoutFields.ts).
 *
 * get_chapter() sends `layout_fields` as open JSON, because its shape depends on `layout`.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.JsonNull
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields

/** What a chapter's layout fields hold. */
sealed interface ChapterLayoutFields {
    /**
     * No fields to draw: prose, a poem or a play, or a recipe the reader only gets a teaser of
     * (the database sends its fields only with the whole chapter). The screen shows `body`.
     */
    data object None : ChapterLayoutFields

    /** A recipe: times, ingredients, steps, allergens. */
    data class Recipe(val fields: RecipeFields) : ChapterLayoutFields

    /** A how-to: materials, tools, safety notes, steps. */
    data class HowTo(val fields: HowToFields) : ChapterLayoutFields

    /**
     * Fields this version of the app can't read, such as a newer allergen. The screen must say
     * the recipe needs a newer app: leaving out an allergen in silence could hurt someone.
     */
    data object NeedsNewerApp : ChapterLayoutFields
}

/** This chapter's layout fields, ready for its page. */
fun ChapterAnswer.readLayoutFields(): ChapterLayoutFields =
    when (layout) {
        "recipe" -> readFields(RecipeFields.serializer(), ChapterLayoutFields::Recipe)
        "how_to" -> readFields(HowToFields.serializer(), ChapterLayoutFields::HowTo)
        else -> ChapterLayoutFields.None
    }

/** Reads the fields with [serializer]. */
private fun <T> ChapterAnswer.readFields(
    serializer: KSerializer<T>,
    wrap: (T) -> ChapterLayoutFields,
): ChapterLayoutFields {
    val stored = layoutFields
    if (stored == null || stored is JsonNull) return ChapterLayoutFields.None
    return try {
        wrap(DataJson.decodeFromJsonElement(serializer, stored))
    } catch (tooNew: SerializationException) {
        ChapterLayoutFields.NeedsNewerApp
    }
}
