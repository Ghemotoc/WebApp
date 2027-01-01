/*
 * A recipe or a how-to while its writer works on it (S1-E16-44; the website's recipeDraft.ts and
 * howToDraft.ts in src/features/writing/lib/).
 * Who calls it: the pages in :shared:ui (ui/recipes) and the chapter's saving in :shared:data.
 * What it calls next: the generated RecipeFields and HowToFields, the shape the database keeps.
 *
 * Both have a photo, rows with amounts, a list of short lines, steps and a story behind them, so
 * one set of windows edits either. contracts/rule-cases/recipe-writing.json holds the cases the
 * website and this file both pass; change the website first, then here.
 */
package tech.ghemotoc.core.rules

import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields

/** What the database takes (src/schemas/layoutFields.ts). */
object LayoutLimits {
    const val AMOUNT_ROWS = 100
    const val STEPS = 100
    const val TIPS = 20
    const val TOOLS = 40
    const val STEP = 2000
    const val HEADING = 80
    const val ITEM = 120
    const val UNIT = 30
    const val TIP = 300
    const val TOOL = 120
    const val CHECK = 300
    const val SERVING_WORD = 40
    const val MAKES = 120
    const val SAFETY_NOTES = 1000
    const val STORY_BEHIND = 4000

    /** Thirty days, for a time in a recipe. */
    const val RECIPE_MINUTES = 43_200

    /** A year, for drying or curing. */
    const val HOW_TO_MINUTES = 525_600

    /** The amounts a row takes, and the servings a recipe takes. */
    val quantities = 0.0001..100_000.0
    val servings = 0.25..1000.0
}

/** The units of a recipe, in the order they are offered. A recipe can also keep a unit of its own. */
val recipeUnits = listOf("g", "kg", "ml", "dl", "l", "tsp", "tbsp", "cup", "piece", "to_taste")

/** A picture and its description. */
data class LayoutPhoto(val id: String, val alt: String)

/**
 * One row of the ingredients or the materials.
 *
 * @property heading the name of a group ("Dough"); such a row has nothing else.
 */
data class AmountRow(
    val heading: String? = null,
    val quantity: Double? = null,
    val unit: String? = null,
    val item: String? = null,
    val note: String? = null,
) {
    /** The row as it is stored: trimmed, and null when nothing is left. */
    fun tidied(): AmountRow? {
        val name = heading.orNothing()
        if (name != null) return AmountRow(heading = name)
        return AmountRow(null, quantity, unit.orNothing(), item.orNothing(), note.orNothing()).takeIf { it != AmountRow() }
    }
}

/** One step. A recipe's can have a timer, a how-to's a line to check. */
data class StepRow(
    val text: String = "",
    val timerMinutes: Int? = null,
    val check: String? = null,
    val photo: LayoutPhoto? = null,
) {
    /** The step as it is stored. One with only a picture stays, so the picture isn't lost; publishing asks for its words. */
    fun tidied(): StepRow? {
        if (text.isBlank() && photo == null) return null
        return copy(text = text.tidiedText(), timerMinutes = timerMinutes?.takeIf { it > 0 }, check = check.orNothing())
    }
}

/** A part that must be filled in before readers get the chapter, as layout_fields_missing() names it. */
enum class MissingPart(val storedName: String) {
    Serves("serves"),
    Difficulty("difficulty"),
    Time("time"),
    Ingredients("ingredients"),
    Materials("materials"),
    Steps("steps"),
    SafetyNotes("safety_notes"),
}

/** A recipe or a how-to. @property lines a recipe's tips or a how-to's tools. */
sealed interface LayoutDraft {
    val photo: LayoutPhoto?
    val amounts: List<AmountRow>
    val steps: List<StepRow>
    val lines: List<String>
    val storyBehind: String

    /** The required parts that are still empty, in the order of the page. */
    val missing: List<MissingPart>

    /** The same draft with some of the parts both kinds have changed. */
    fun with(
        photo: LayoutPhoto? = this.photo,
        amounts: List<AmountRow> = this.amounts,
        steps: List<StepRow> = this.steps,
        lines: List<String> = this.lines,
        storyBehind: String = this.storyBehind,
    ): LayoutDraft

    /** The draft as it is stored: trimmed, without empty rows. */
    fun tidied(): LayoutDraft

    /** True while nothing is filled in; a tick alone doesn't count. */
    val isEmpty: Boolean

    /** The numbers, from 1, of the steps without words. */
    val emptySteps: List<Int> get() = steps.indices.filter { steps[it].text.isBlank() }.map { it + 1 }
}

/** A recipe. */
data class RecipeDraft(
    override val photo: LayoutPhoto? = null,
    val servesAmount: Double? = null,
    val servesUnit: String = "",
    val prepMinutes: Int? = null,
    val cookMinutes: Int? = null,
    val restMinutes: Int? = null,
    override val amounts: List<AmountRow> = emptyList(),
    override val steps: List<StepRow> = emptyList(),
    override val lines: List<String> = emptyList(),
    override val storyBehind: String = "",
    val allergens: List<RecipeFields.AllergensItem> = emptyList(),
    val diet: List<RecipeFields.DietItem> = emptyList(),
) : LayoutDraft {
    /** Its times added up; null while there is none. */
    val totalMinutes: Int? get() = listOfNotNull(prepMinutes, cookMinutes, restMinutes).takeIf { it.isNotEmpty() }?.sum()

    override val missing: List<MissingPart>
        get() = listOfNotNull(
            MissingPart.Serves.takeIf { servesAmount == null },
            MissingPart.Time.takeIf { prepMinutes == null && cookMinutes == null },
            MissingPart.Ingredients.takeIf { amounts.none { !it.item.isNullOrBlank() } },
            MissingPart.Steps.takeIf { steps.none { it.text.isNotBlank() } },
        )

    override fun with(photo: LayoutPhoto?, amounts: List<AmountRow>, steps: List<StepRow>, lines: List<String>, storyBehind: String) =
        copy(photo = photo, amounts = amounts, steps = steps, lines = lines, storyBehind = storyBehind)

    override fun tidied() = copy(
        servesUnit = onOneLine(servesUnit),
        amounts = amounts.mapNotNull { it.tidied() },
        steps = steps.mapNotNull { it.tidied()?.copy(check = null) },
        lines = lines.tidiedLines(),
        storyBehind = storyBehind.tidiedText(),
    )

    override val isEmpty: Boolean get() = tidied().copy(allergens = emptyList(), diet = emptyList()) == RecipeDraft()

    /** The shape the database keeps. */
    fun toFields(): RecipeFields = with(tidied()) {
        RecipeFields(
            picture = photo?.let { RecipeFields.Picture(it.id, it.alt) },
            serves = RecipeFields.Serves(servesAmount, servesUnit.orNothing()).takeIf { it != RecipeFields.Serves() },
            prepMinutes = prepMinutes,
            cookMinutes = cookMinutes,
            restMinutes = restMinutes,
            ingredients = amounts.map { RecipeFields.IngredientsItem(it.heading, it.quantity, it.unit, it.item, it.note) },
            steps = steps.map { step ->
                RecipeFields.StepsItem(step.text, step.timerMinutes, step.photo?.let { RecipeFields.StepsItem.Picture(it.id, it.alt) })
            },
            tips = lines,
            storyBehind = storyBehind.takeIf { it.isNotEmpty() },
            allergens = allergens,
            diet = diet,
        )
    }

    companion object {
        /** The recipe in the database's [fields]. */
        fun of(fields: RecipeFields) = RecipeDraft(
            photo = fields.picture?.let { LayoutPhoto(it.id, it.alt) },
            servesAmount = fields.serves?.amount,
            servesUnit = fields.serves?.unit.orEmpty(),
            prepMinutes = fields.prepMinutes,
            cookMinutes = fields.cookMinutes,
            restMinutes = fields.restMinutes,
            amounts = fields.ingredients.map { AmountRow(it.heading, it.quantity, it.unit, it.item, it.note) },
            steps = fields.steps.map { step ->
                StepRow(step.text, timerMinutes = step.timerMinutes, photo = step.picture?.let { LayoutPhoto(it.id, it.alt) })
            },
            lines = fields.tips,
            storyBehind = fields.storyBehind.orEmpty(),
            allergens = fields.allergens,
            diet = fields.diet,
        )
    }
}

/**
 * A how-to.
 *
 * @property isRisky sharp or power tools, heat or chemicals: the safety notes become required.
 * @property waitingMinutes kept as it was saved: no page has a field for it yet.
 */
data class HowToDraft(
    override val photo: LayoutPhoto? = null,
    val difficulty: HowToFields.Difficulty? = null,
    val totalMinutes: Int? = null,
    val makes: String = "",
    override val amounts: List<AmountRow> = emptyList(),
    override val lines: List<String> = emptyList(),
    val safetyNotes: String = "",
    override val steps: List<StepRow> = emptyList(),
    override val storyBehind: String = "",
    val isRisky: Boolean = false,
    val waitingMinutes: Int? = null,
) : LayoutDraft {
    override val missing: List<MissingPart>
        get() = listOfNotNull(
            MissingPart.Difficulty.takeIf { difficulty == null },
            MissingPart.Time.takeIf { totalMinutes == null },
            MissingPart.Materials.takeIf { amounts.none { !it.item.isNullOrBlank() } },
            MissingPart.Steps.takeIf { steps.none { it.text.isNotBlank() } },
            MissingPart.SafetyNotes.takeIf { isRisky && safetyNotes.isBlank() },
        )

    override fun with(photo: LayoutPhoto?, amounts: List<AmountRow>, steps: List<StepRow>, lines: List<String>, storyBehind: String) =
        copy(photo = photo, amounts = amounts, steps = steps, lines = lines, storyBehind = storyBehind)

    override fun tidied() = copy(
        makes = onOneLine(makes),
        amounts = amounts.mapNotNull { it.tidied() },
        lines = lines.tidiedLines(),
        safetyNotes = safetyNotes.tidiedText(),
        steps = steps.mapNotNull { it.tidied()?.copy(timerMinutes = null) },
        storyBehind = storyBehind.tidiedText(),
    )

    override val isEmpty: Boolean get() = tidied().copy(isRisky = false, waitingMinutes = null) == HowToDraft()

    /** The shape the database keeps. */
    fun toFields(): HowToFields = with(tidied()) {
        HowToFields(
            picture = photo?.let { HowToFields.Picture(it.id, it.alt) },
            difficulty = difficulty,
            totalMinutes = totalMinutes,
            makes = makes.orNothing(),
            riskyWork = true.takeIf { isRisky },
            waitingMinutes = waitingMinutes,
            materials = amounts.map { HowToFields.MaterialsItem(it.quantity, it.unit, it.item, it.note) },
            tools = lines,
            safetyNotes = safetyNotes.takeIf { it.isNotEmpty() },
            steps = steps.map { step ->
                HowToFields.StepsItem(step.text, step.check, step.photo?.let { HowToFields.StepsItem.Picture(it.id, it.alt) })
            },
            storyBehind = storyBehind.takeIf { it.isNotEmpty() },
        )
    }

    companion object {
        /** The how-to in the database's [fields]. */
        fun of(fields: HowToFields) = HowToDraft(
            photo = fields.picture?.let { LayoutPhoto(it.id, it.alt) },
            difficulty = fields.difficulty,
            totalMinutes = fields.totalMinutes,
            makes = fields.makes.orEmpty(),
            amounts = fields.materials.map { AmountRow(null, it.quantity, it.unit, it.item, it.note) },
            lines = fields.tools,
            safetyNotes = fields.safetyNotes.orEmpty(),
            steps = fields.steps.map { step ->
                StepRow(step.text, check = step.check, photo = step.picture?.let { LayoutPhoto(it.id, it.alt) })
            },
            storyBehind = fields.storyBehind.orEmpty(),
            isRisky = fields.riskyWork == true,
            waitingMinutes = fields.waitingMinutes,
        )
    }
}

/** The time of a how-to from its hours and minutes, at most a year; null when both are empty or zero. */
fun howToMinutes(hours: Int?, minutes: Int?): Int? {
    // Counted in longs: a typing mistake such as 99999999 hours is more than an Int holds.
    val total = (hours ?: 0).toLong() * MINUTES_IN_HOUR + (minutes ?: 0)
    return total.coerceAtMost(LayoutLimits.HOW_TO_MINUTES.toLong()).toInt().takeIf { it > 0 }
}

private const val MINUTES_IN_HOUR = 60

/** What a written chapter starts a recipe or a how-to with. */
data class StartFromText(val photo: LayoutPhoto?, val steps: List<StepRow>)

/**
 * One step a paragraph, so no word is lost when a written chapter becomes a recipe or a how-to. A
 * picture before the first words is the photo at the top; any other goes with the step before it,
 * or on a step of its own when that one has a picture.
 *
 * @param text paragraphs with an empty line between them; a picture is a paragraph as it is stored.
 */
fun startFromParagraphs(text: String): StartFromText {
    var photo: LayoutPhoto? = null
    val steps = mutableListOf<StepRow>()
    for (paragraph in paragraphsOnOneLine(text)) {
        val picture = onlyPictureIn(paragraph)
        val last = steps.lastOrNull()
        when {
            picture == null -> steps += piecesOf(paragraph).map { StepRow(it) }
            last == null && photo == null -> photo = picture
            last != null && last.photo == null -> steps[steps.lastIndex] = last.copy(photo = picture)
            else -> steps += StepRow(photo = picture)
        }
    }
    return StartFromText(photo, steps.take(LayoutLimits.STEPS))
}

/** A paragraph cut at spaces into pieces a step can hold. */
private fun piecesOf(paragraph: String): List<String> {
    val pieces = mutableListOf<String>()
    var rest = paragraph
    while (rest.length > LayoutLimits.STEP) {
        val space = rest.lastIndexOf(' ', LayoutLimits.STEP)
        val cut = if (space > 0) space else LayoutLimits.STEP
        pieces += rest.substring(0, cut).trim()
        rest = rest.substring(cut).trim()
    }
    if (rest.isNotEmpty()) pieces += rest
    return pieces
}

/** The list with the entry at [index] moved up (-1) or down (1); the same list when it is at that end. */
fun <T> List<T>.moved(index: Int, by: Int): List<T> {
    val target = index + by
    if (index !in indices || target !in indices) return this
    return toMutableList().apply { add(target, removeAt(index)) }
}

private val tooManyLines = Regex("\n{3,}")

/** A text of one line as the database keeps it; null when nothing is left. */
private fun String?.orNothing(): String? = this?.let { onOneLine(it) }?.takeIf { it.isNotEmpty() }

/** A text of more lines as the database keeps it. */
private fun String.tidiedText(): String = trim().replace(tooManyLines, "\n\n")

private fun List<String>.tidiedLines(): List<String> = map { onOneLine(it) }.filter { it.isNotEmpty() }
