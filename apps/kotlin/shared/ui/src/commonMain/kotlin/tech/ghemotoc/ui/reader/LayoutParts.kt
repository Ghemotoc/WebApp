/*
 * Turns a recipe's or a how-to's fields into the parts the reader draws (APPS-HUB-3; the website's
 * RecipeChapter.tsx and HowToChapter.tsx, LAYOUTS-5).
 * Who calls it: readerText().
 * What it calls next: nothing but the texts; the plain rules at the foot are tested in
 * LayoutPartsTest.
 *
 * Changing the servings, step timers, ticks and the cook view stay on the website for now.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import kotlin.math.pow
import kotlin.math.roundToLong
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.decimalText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.recipes__allergens__celery
import tech.ghemotoc.ui.resources.recipes__allergens__crustaceans
import tech.ghemotoc.ui.resources.recipes__allergens__eggs
import tech.ghemotoc.ui.resources.recipes__allergens__fish
import tech.ghemotoc.ui.resources.recipes__allergens__gluten
import tech.ghemotoc.ui.resources.recipes__allergens__lupin
import tech.ghemotoc.ui.resources.recipes__allergens__milk
import tech.ghemotoc.ui.resources.recipes__allergens__molluscs
import tech.ghemotoc.ui.resources.recipes__allergens__mustard
import tech.ghemotoc.ui.resources.recipes__allergens__nuts
import tech.ghemotoc.ui.resources.recipes__allergens__peanuts
import tech.ghemotoc.ui.resources.recipes__allergens__sesame
import tech.ghemotoc.ui.resources.recipes__allergens__soya
import tech.ghemotoc.ui.resources.recipes__allergens__sulphites
import tech.ghemotoc.ui.resources.recipes__contains
import tech.ghemotoc.ui.resources.recipes__diets__gluten_free
import tech.ghemotoc.ui.resources.recipes__diets__vegan
import tech.ghemotoc.ui.resources.recipes__diets__vegetarian
import tech.ghemotoc.ui.resources.recipes__facts__cook
import tech.ghemotoc.ui.resources.recipes__facts__prep
import tech.ghemotoc.ui.resources.recipes__facts__rest
import tech.ghemotoc.ui.resources.recipes__facts__serves
import tech.ghemotoc.ui.resources.recipes__facts__total
import tech.ghemotoc.ui.resources.recipes__howTo__check
import tech.ghemotoc.ui.resources.recipes__howTo__facts__difficulty
import tech.ghemotoc.ui.resources.recipes__howTo__facts__makes
import tech.ghemotoc.ui.resources.recipes__howTo__facts__time
import tech.ghemotoc.ui.resources.recipes__howTo__levels__advanced
import tech.ghemotoc.ui.resources.recipes__howTo__levels__easy
import tech.ghemotoc.ui.resources.recipes__howTo__levels__some_practice
import tech.ghemotoc.ui.resources.recipes__howTo__materials
import tech.ghemotoc.ui.resources.recipes__howTo__safetyNotes
import tech.ghemotoc.ui.resources.recipes__howTo__steps
import tech.ghemotoc.ui.resources.recipes__howTo__tools
import tech.ghemotoc.ui.resources.recipes__ingredients__heading
import tech.ghemotoc.ui.resources.recipes__safety__line
import tech.ghemotoc.ui.resources.recipes__safety__title
import tech.ghemotoc.ui.resources.recipes__steps__heading
import tech.ghemotoc.ui.resources.recipes__storyBehind
import tech.ghemotoc.ui.resources.recipes__time__days
import tech.ghemotoc.ui.resources.recipes__time__hours
import tech.ghemotoc.ui.resources.recipes__time__minutes
import tech.ghemotoc.ui.resources.recipes__tips
import tech.ghemotoc.ui.resources.recipes__units__cup
import tech.ghemotoc.ui.resources.recipes__units__dl
import tech.ghemotoc.ui.resources.recipes__units__g
import tech.ghemotoc.ui.resources.recipes__units__kg
import tech.ghemotoc.ui.resources.recipes__units__l
import tech.ghemotoc.ui.resources.recipes__units__ml
import tech.ghemotoc.ui.resources.recipes__units__piece
import tech.ghemotoc.ui.resources.recipes__units__tbsp
import tech.ghemotoc.ui.resources.recipes__units__to_taste
import tech.ghemotoc.ui.resources.recipes__units__tsp

private const val SECTION = 2
private const val SUBSECTION = 3

/** The recipe, top to bottom, as the website has it. */
@Composable
internal fun recipeParts(fields: RecipeFields, writerName: String, language: String): List<ChapterPart> {
    val total = listOfNotNull(fields.prepMinutes, fields.cookMinutes, fields.restMinutes).takeIf { it.isNotEmpty() }?.sum()
    val serves = fields.serves?.amount?.let { listOfNotNull(quantityText(it, language), fields.serves?.unit).joinToString(" ") }
    val facts = factsParagraph(
        Res.string.recipes__facts__serves to serves,
        Res.string.recipes__facts__prep to minutesText(fields.prepMinutes),
        Res.string.recipes__facts__cook to minutesText(fields.cookMinutes),
        Res.string.recipes__facts__rest to minutesText(fields.restMinutes),
        Res.string.recipes__facts__total to minutesText(total),
    )
    val steps = fields.steps.map { step ->
        listOf(paragraph(listOfNotNull(step.text, minutesText(step.timerMinutes)).joinToString(" · ")))
    }
    return facts + section(Res.string.recipes__ingredients__heading, ingredientParts(fields.ingredients, language)) +
        section(Res.string.recipes__steps__heading, listParts(steps, firstNumber = 1)) +
        section(Res.string.recipes__tips, listParts(fields.tips.map { listOf(paragraph(it)) })) +
        storyBehindParts(fields.storyBehind, writerName) + containsParts(fields) + safetyParts()
}

/** The guide, top to bottom, as the website has it. */
@Composable
internal fun howToParts(fields: HowToFields, writerName: String, language: String): List<ChapterPart> {
    val facts = factsParagraph(
        Res.string.recipes__howTo__facts__difficulty to fields.difficulty?.let { stringResource(difficultyName(it)) },
        Res.string.recipes__howTo__facts__time to minutesText(fields.totalMinutes),
        Res.string.recipes__howTo__facts__makes to fields.makes,
    )
    val materials = fields.materials.map { listOf(paragraph(amountLine(it.quantity, it.unit, it.item, it.note, language))) }
    val steps = fields.steps.map { step ->
        val check = step.check?.let { paragraph(stringResource(Res.string.recipes__howTo__check, it)) }
        listOfNotNull(paragraph(step.text), check)
    }
    val safety = fields.safetyNotes?.let { listOf(paragraph(it)) }.orEmpty()
    return facts + section(Res.string.recipes__howTo__materials, listParts(materials)) +
        section(Res.string.recipes__howTo__tools, listParts(fields.tools.map { listOf(paragraph(it)) })) +
        section(Res.string.recipes__howTo__safetyNotes, safety) +
        section(Res.string.recipes__howTo__steps, listParts(steps, firstNumber = 1)) +
        storyBehindParts(fields.storyBehind, writerName)
}

/** Plain words as a paragraph: the fields hold no Markdown. */
private fun paragraph(words: String) = ChapterPart.Paragraph(listOf(TextRun.Words(words)))

/** A heading and what is under it, or nothing for an empty section. */
@Composable
private fun section(heading: StringResource, parts: List<ChapterPart>): List<ChapterPart> {
    if (parts.isEmpty()) return emptyList()
    return listOf(ChapterPart.Heading(SECTION, listOf(TextRun.Words(stringResource(heading))))) + parts
}

/** One list, or nothing when it has no items. */
private fun listParts(items: List<List<ChapterPart>>, firstNumber: Int? = null): List<ChapterPart> =
    if (items.isEmpty()) emptyList() else listOf(ChapterPart.ItemList(firstNumber, items))

/** "Serves 4 · Prep 20 min", with the names in bold; only the facts the writer filled in. */
@Composable
private fun factsParagraph(vararg facts: Pair<StringResource, String?>): List<ChapterPart> {
    val runs = mutableListOf<TextRun>()
    for ((name, value) in facts) {
        if (value == null) continue
        if (runs.isNotEmpty()) runs += TextRun.Words(" · ")
        runs += TextRun.Words(stringResource(name), isBold = true)
        runs += TextRun.Words(" $value")
    }
    return if (runs.isEmpty()) emptyList() else listOf(ChapterPart.Paragraph(runs))
}

/** The ingredients, in a new list after each of the writer's headings ("For the dough"). */
@Composable
private fun ingredientParts(rows: List<RecipeFields.IngredientsItem>, language: String): List<ChapterPart> {
    val parts = mutableListOf<ChapterPart>()
    var items = mutableListOf<List<ChapterPart>>()
    for (row in rows) {
        val heading = row.heading
        if (heading == null) {
            items += listOf(paragraph(amountLine(row.quantity, row.unit, row.item, row.note, language)))
        } else {
            parts += listParts(items)
            items = mutableListOf()
            parts += ChapterPart.Heading(SUBSECTION, listOf(TextRun.Words(heading)))
        }
    }
    return parts + listParts(items)
}

/** "1.5 cups flour, sifted". */
@Composable
private fun amountLine(quantity: Double?, unit: String?, item: String?, note: String?, language: String): String {
    val unitWord = unit?.let { known -> unitName(known)?.let { stringResource(it) } ?: known }
    val line = listOfNotNull(quantity?.let { quantityText(it, language) }, unitWord, item).joinToString(" ")
    return if (note.isNullOrBlank()) line else "$line, $note"
}

/** Why the writer makes it, and who that is. */
@Composable
private fun storyBehindParts(story: String?, writerName: String): List<ChapterPart> {
    if (story.isNullOrBlank()) return emptyList()
    val paragraphs = story.split("\n").filter { it.isNotBlank() }.map { paragraph(it.trim()) }
    return section(Res.string.recipes__storyBehind, paragraphs + paragraph(writerName))
}

/** "Contains: milk, eggs · Vegetarian", or nothing when the writer named none. */
@Composable
private fun containsParts(fields: RecipeFields): List<ChapterPart> {
    val allergens = fields.allergens.map { stringResource(allergenName(it)).lowercase() }
    val diets = fields.diet.map { stringResource(dietName(it)) }
    val runs = mutableListOf<TextRun>()
    if (allergens.isNotEmpty()) {
        runs += TextRun.Words(stringResource(Res.string.recipes__contains), isBold = true)
        runs += TextRun.Words(" " + allergens.joinToString(", "))
    }
    if (diets.isNotEmpty()) runs += TextRun.Words((if (runs.isEmpty()) "" else " · ") + diets.joinToString(" · "))
    return if (runs.isEmpty()) emptyList() else listOf(ChapterPart.Paragraph(runs))
}

/** The reminder about allergens and cook times under every recipe. */
@Composable
private fun safetyParts(): List<ChapterPart> = listOf(
    ChapterPart.Paragraph(
        listOf(
            TextRun.Words(stringResource(Res.string.recipes__safety__title), isBold = true),
            TextRun.Words(" " + stringResource(Res.string.recipes__safety__line, GhemotocBrand.productName)),
        ),
    ),
)

/** "1 h 20 min", or null when there is no time. */
@Composable
private fun minutesText(minutes: Int?): String? {
    val time = timeParts(minutes ?: return null)
    val words = mutableListOf<String>()
    if (time.days > 0) words += stringResource(Res.string.recipes__time__days, time.days)
    if (time.hours > 0) words += stringResource(Res.string.recipes__time__hours, time.hours)
    if (time.minutes > 0 || words.isEmpty()) words += stringResource(Res.string.recipes__time__minutes, time.minutes)
    return words.joinToString(" ")
}

/** A time split for its words. */
data class TimeParts(val days: Int, val hours: Int, val minutes: Int)

private const val MINUTES_IN_HOUR = 60
private const val MINUTES_IN_DAY = 1440

/** Splits [totalMinutes] into days, hours and minutes (timeParts() on the website). */
fun timeParts(totalMinutes: Int): TimeParts = TimeParts(
    days = totalMinutes / MINUTES_IN_DAY,
    hours = totalMinutes % MINUTES_IN_DAY / MINUTES_IN_HOUR,
    minutes = totalMinutes % MINUTES_IN_HOUR,
)

/**
 * An amount as a cook reads it: 250, 1.5 or 0.25, with a comma in most languages (formatQuantity() on
 * the website: no decimals from 10, one from 1, two under 1).
 */
fun quantityText(quantity: Double, language: String): String {
    val digits = if (quantity >= 10) 0 else if (quantity >= 1) 1 else 2
    val scale = 10.0.pow(digits)
    val rounded = (quantity * scale).roundToLong() / scale
    val text = if (rounded % 1.0 == 0.0) rounded.toLong().toString() else rounded.toString()
    return decimalText(text, language)
}

/** The name of a unit the editor offers, or null for one the writer typed. */
private fun unitName(unit: String): StringResource? = when (unit) {
    "g" -> Res.string.recipes__units__g
    "kg" -> Res.string.recipes__units__kg
    "ml" -> Res.string.recipes__units__ml
    "dl" -> Res.string.recipes__units__dl
    "l" -> Res.string.recipes__units__l
    "tsp" -> Res.string.recipes__units__tsp
    "tbsp" -> Res.string.recipes__units__tbsp
    "cup" -> Res.string.recipes__units__cup
    "piece" -> Res.string.recipes__units__piece
    "to_taste" -> Res.string.recipes__units__to_taste
    else -> null
}

/** The name of a level. */
private fun difficultyName(level: HowToFields.Difficulty): StringResource = when (level) {
    HowToFields.Difficulty.EASY -> Res.string.recipes__howTo__levels__easy
    HowToFields.Difficulty.SOME_PRACTICE -> Res.string.recipes__howTo__levels__some_practice
    HowToFields.Difficulty.ADVANCED -> Res.string.recipes__howTo__levels__advanced
}

/** The name of a diet. */
private fun dietName(diet: RecipeFields.DietItem): StringResource = when (diet) {
    RecipeFields.DietItem.VEGETARIAN -> Res.string.recipes__diets__vegetarian
    RecipeFields.DietItem.VEGAN -> Res.string.recipes__diets__vegan
    RecipeFields.DietItem.GLUTEN_FREE -> Res.string.recipes__diets__gluten_free
}

/** The name of an allergen (the EU's fourteen, Regulation 1169/2011, Annex II). */
private fun allergenName(allergen: RecipeFields.AllergensItem): StringResource = when (allergen) {
    RecipeFields.AllergensItem.CELERY -> Res.string.recipes__allergens__celery
    RecipeFields.AllergensItem.GLUTEN -> Res.string.recipes__allergens__gluten
    RecipeFields.AllergensItem.CRUSTACEANS -> Res.string.recipes__allergens__crustaceans
    RecipeFields.AllergensItem.EGGS -> Res.string.recipes__allergens__eggs
    RecipeFields.AllergensItem.FISH -> Res.string.recipes__allergens__fish
    RecipeFields.AllergensItem.LUPIN -> Res.string.recipes__allergens__lupin
    RecipeFields.AllergensItem.MILK -> Res.string.recipes__allergens__milk
    RecipeFields.AllergensItem.MOLLUSCS -> Res.string.recipes__allergens__molluscs
    RecipeFields.AllergensItem.MUSTARD -> Res.string.recipes__allergens__mustard
    RecipeFields.AllergensItem.NUTS -> Res.string.recipes__allergens__nuts
    RecipeFields.AllergensItem.PEANUTS -> Res.string.recipes__allergens__peanuts
    RecipeFields.AllergensItem.SESAME -> Res.string.recipes__allergens__sesame
    RecipeFields.AllergensItem.SOYA -> Res.string.recipes__allergens__soya
    RecipeFields.AllergensItem.SULPHITES -> Res.string.recipes__allergens__sulphites
}
