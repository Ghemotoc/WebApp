/*
 * The words of a recipe and a how-to guide: amounts, times, facts, allergens and levels
 * (APPS-HUB-3; S1-E16-26; the website's recipes.json).
 * Who calls it: LayoutRowViews, StepTimerButton and CookView.
 * What it calls next: the sums in RecipeAmounts.kt and the texts.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.RecipeAmount
import tech.ghemotoc.core.rules.formatQuantity
import tech.ghemotoc.core.rules.timeParts
import tech.ghemotoc.ui.components.FACT_DOT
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
import tech.ghemotoc.ui.resources.recipes__howTo__facts__makes
import tech.ghemotoc.ui.resources.recipes__howTo__levels__advanced
import tech.ghemotoc.ui.resources.recipes__howTo__levels__easy
import tech.ghemotoc.ui.resources.recipes__howTo__levels__some_practice
import tech.ghemotoc.ui.resources.recipes__time__days
import tech.ghemotoc.ui.resources.recipes__time__hours
import tech.ghemotoc.ui.resources.recipes__time__minutes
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
import tech.ghemotoc.ui.stories.keptTogether
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage

/** "1 h 20 min". */
@Composable
internal fun minutesText(minutes: Int): String {
    val time = timeParts(minutes)
    val words = mutableListOf<String>()
    if (time.days > 0) words += stringResource(Res.string.recipes__time__days, time.days)
    if (time.hours > 0) words += stringResource(Res.string.recipes__time__hours, time.hours)
    if (time.minutes > 0 || words.isEmpty()) words += stringResource(Res.string.recipes__time__minutes, time.minutes)
    // The number and its unit stay on one line.
    return words.joinToString(" ").keptTogether()
}

/** "250 g", "1.5 cups" or "to taste"; null for an item without an amount. */
@Composable
internal fun amountText(amount: RecipeAmount): String? {
    val language = interfaceLanguage()
    val unit = amount.unit?.let { known -> unitName(known)?.let { stringResource(it) } ?: known }
    val words = listOfNotNull(amount.quantity?.let { formatQuantity(it, language) }, unit)
    return if (words.isEmpty()) null else words.joinToString(" ").keptTogether()
}

/** "Prep 30 min · Cook 15 min": only what the writer filled in, each with its name. */
@Composable
internal fun recipeFacts(fields: RecipeFields): String = metaLine(
    fields.serves?.unit?.let { unit -> servesText(fields.serves?.amount, unit) },
    timeFact(Res.string.recipes__facts__prep, fields.prepMinutes),
    timeFact(Res.string.recipes__facts__cook, fields.cookMinutes),
    timeFact(Res.string.recipes__facts__rest, fields.restMinutes),
)

/** "Serves 12 dumplings": the row with the servings has only the number, so the writer's word stands here. */
@Composable
private fun servesText(amount: Double?, unit: String): String =
    listOfNotNull(stringResource(Res.string.recipes__facts__serves), amount?.let { formatQuantity(it, interfaceLanguage()) }, unit)
        .joinToString(" ").keptTogether()

/** "Prep 30 min", or null for a time the writer left out. */
@Composable
private fun timeFact(name: StringResource, minutes: Int?): String? =
    minutes?.let { "${stringResource(name)} ${minutesText(it)}".keptTogether() }

/** "Some practice · 2 h · Makes 4 legs". */
@Composable
internal fun guideFacts(fields: HowToFields): String = metaLine(
    fields.difficulty?.let { stringResource(difficultyName(it)) }?.keptTogether(),
    fields.totalMinutes?.let { minutesText(it) },
    fields.makes?.let { "${stringResource(Res.string.recipes__howTo__facts__makes)} $it" },
)

/** "Contains: milk, eggs · Vegetarian", or null when the writer named none. */
@Composable
internal fun containsText(fields: RecipeFields): String? {
    val allergens = fields.allergens.map { stringResource(allergenName(it)).lowercase() }
    val contains = if (allergens.isEmpty()) null else "${stringResource(Res.string.recipes__contains)} ${allergens.joinToString(", ")}"
    val facts = listOfNotNull(contains) + fields.diet.map { stringResource(dietName(it)) }
    return if (facts.isEmpty()) null else facts.joinToString(FACT_DOT)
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
internal fun difficultyName(level: HowToFields.Difficulty): StringResource = when (level) {
    HowToFields.Difficulty.EASY -> Res.string.recipes__howTo__levels__easy
    HowToFields.Difficulty.SOME_PRACTICE -> Res.string.recipes__howTo__levels__some_practice
    HowToFields.Difficulty.ADVANCED -> Res.string.recipes__howTo__levels__advanced
}

/** The name of a diet. */
internal fun dietName(diet: RecipeFields.DietItem): StringResource = when (diet) {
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
