/*
 * What a recipe or a how-to guide is made of, one row of the reader each (S1-E16-26; the website's
 * RecipeChapter.tsx and HowToChapter.tsx, LAYOUTS-5).
 * Who calls it: readerText() builds the rows; LayoutRowViews draws them.
 * What it calls next: nothing; both functions are plain and tested in LayoutRowsTest.
 */
package tech.ghemotoc.ui.reader

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.RecipeAmount
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.recipes__howTo__materials
import tech.ghemotoc.ui.resources.recipes__howTo__steps
import tech.ghemotoc.ui.resources.recipes__howTo__tools
import tech.ghemotoc.ui.resources.recipes__ingredients__heading
import tech.ghemotoc.ui.resources.recipes__steps__heading
import tech.ghemotoc.ui.resources.recipes__storyBehind
import tech.ghemotoc.ui.resources.recipes__tips

/** The lists a reader can tick; [key] is its name in the phone's notes, as on the website. */
enum class TickList(val key: String) {
    INGREDIENTS("ingredients"),
    MATERIALS("materials"),
    TOOLS("tools"),
    GUIDE_STEPS("steps"),
}

/** One row of a recipe or a guide. */
sealed interface LayoutRow : ChapterPart {
    /** The writer's words in it, which say how long the row is for the reading line. */
    val words: String

    /** The name, the book and the times over a recipe. */
    data class RecipeHead(val fields: RecipeFields) : LayoutRow {
        override val words = ""
    }

    /** The name, the book and the level over a guide. */
    data class GuideHead(val fields: HowToFields) : LayoutRow {
        override val words = ""
    }

    /** The name of a part, such as Ingredients. @property opensCookView true over a recipe's steps. */
    data class PartName(val name: StringResource, val opensCookView: Boolean = false) : LayoutRow {
        override val words = ""
    }

    /** The number of servings, with less and more. */
    data object Servings : LayoutRow {
        override val words = ""
    }

    /** The writer's own heading among the ingredients, such as "Dough". */
    data class GroupName(override val words: String) : LayoutRow

    /**
     * Something to get ready, which the reader ticks.
     *
     * @property place where it stands in its list, which is how the tick is kept.
     * @property amount as the writer wrote it, for the recipe's own servings.
     */
    data class Tick(val list: TickList, val place: Int, val amount: RecipeAmount, override val words: String) : LayoutRow

    /** A step of a recipe. @property minutes its timer, or null. @property photo what it looks like, or null. */
    data class RecipeStep(
        val place: Int,
        override val words: String,
        val minutes: Int?,
        val photo: ChapterPart.Picture? = null,
    ) : LayoutRow

    /**
     * A step of a guide, which the reader ticks.
     *
     * @property check how to see that it went right, or null.
     * @property photo as for a recipe.
     */
    data class GuideStep(
        val place: Int,
        override val words: String,
        val check: String?,
        val photo: ChapterPart.Picture? = null,
    ) : LayoutRow

    /** What can go wrong in a guide; it stands before the steps. */
    data class SafetyNotes(override val words: String) : LayoutRow

    /** A tip, or a paragraph of the story behind a recipe. */
    data class Words(override val words: String) : LayoutRow

    /** The allergens and diets, and the reminder every recipe ends with. */
    data class Contains(val fields: RecipeFields) : LayoutRow {
        override val words = ""
    }
}

/** The recipe, top to bottom, with the photo of the dish under its name (S1-E16-15). */
fun recipeRows(fields: RecipeFields): List<ChapterPart> = buildList {
    add(LayoutRow.RecipeHead(fields))
    fields.picture?.let { add(ChapterPart.Picture(it.id, it.alt)) }
    if (fields.ingredients.isNotEmpty()) {
        add(LayoutRow.PartName(Res.string.recipes__ingredients__heading))
        // Without the writer's number there is nothing to work the amounts out from.
        if (fields.writtenServes > 0) add(LayoutRow.Servings)
        fields.ingredients.forEachIndexed { place, row -> add(ingredientRow(place, row)) }
    }
    if (fields.steps.isNotEmpty()) {
        add(LayoutRow.PartName(Res.string.recipes__steps__heading, opensCookView = true))
        fields.steps.forEachIndexed { place, step ->
            val photo = step.picture?.let { ChapterPart.Picture(it.id, it.alt) }
            add(LayoutRow.RecipeStep(place, step.text, step.timerMinutes, photo))
        }
    }
    addWords(Res.string.recipes__tips, fields.tips)
    addWords(Res.string.recipes__storyBehind, paragraphsOf(fields.storyBehind))
    add(LayoutRow.Contains(fields))
}

/** The guide, top to bottom: the safety notes stand before the first step. */
fun guideRows(fields: HowToFields): List<ChapterPart> = buildList {
    add(LayoutRow.GuideHead(fields))
    fields.picture?.let { add(ChapterPart.Picture(it.id, it.alt)) }
    if (fields.materials.isNotEmpty()) {
        add(LayoutRow.PartName(Res.string.recipes__howTo__materials))
        fields.materials.forEachIndexed { place, row ->
            val amount = RecipeAmount(row.quantity, row.unit)
            add(LayoutRow.Tick(TickList.MATERIALS, place, amount, itemWords(row.item, row.note)))
        }
    }
    if (fields.tools.isNotEmpty()) {
        add(LayoutRow.PartName(Res.string.recipes__howTo__tools))
        fields.tools.forEachIndexed { place, tool ->
            // A tool has no amount in front, so its line starts with a capital (Sasha's rules, K02).
            add(LayoutRow.Tick(TickList.TOOLS, place, RecipeAmount(null, null), tool.replaceFirstChar { it.uppercase() }))
        }
    }
    fields.safetyNotes?.takeIf { it.isNotBlank() }?.let { add(LayoutRow.SafetyNotes(it.trim())) }
    if (fields.steps.isNotEmpty()) {
        add(LayoutRow.PartName(Res.string.recipes__howTo__steps))
        fields.steps.forEachIndexed { place, step ->
            val photo = step.picture?.let { ChapterPart.Picture(it.id, it.alt) }
            add(LayoutRow.GuideStep(place, step.text, step.check, photo))
        }
    }
    addWords(Res.string.recipes__storyBehind, paragraphsOf(fields.storyBehind))
}

/** How many the recipe is written for, or 0 when the writer didn't say. */
internal val RecipeFields.writtenServes: Double get() = serves?.amount ?: 0.0

/** An ingredient, or the heading over the next few. */
private fun ingredientRow(place: Int, row: RecipeFields.IngredientsItem): LayoutRow {
    val heading = row.heading
    if (heading != null) return LayoutRow.GroupName(heading)
    return LayoutRow.Tick(TickList.INGREDIENTS, place, RecipeAmount(row.quantity, row.unit), itemWords(row.item, row.note))
}

/** "floury potatoes, boiled": what it is and the writer's note. */
private fun itemWords(item: String?, note: String?): String = listOf(item, note).filterNot { it.isNullOrBlank() }.joinToString(", ")

/** A part's name and its paragraphs, or nothing when the writer left the part out. */
private fun MutableList<ChapterPart>.addWords(name: StringResource, paragraphs: List<String>) {
    if (paragraphs.isEmpty()) return
    add(LayoutRow.PartName(name))
    paragraphs.forEach { add(LayoutRow.Words(it)) }
}

/** The writer's new lines each start a paragraph. */
private fun paragraphsOf(text: String?): List<String> = text.orEmpty().split("\n").map { it.trim() }.filter { it.isNotEmpty() }
