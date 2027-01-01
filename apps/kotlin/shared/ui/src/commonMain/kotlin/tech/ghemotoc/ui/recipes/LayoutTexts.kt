/*
 * The words of the pages where a recipe or a how-to is written, in the language of the app
 * (S1-E16-44; the website's editor.json).
 * Who calls it: LayoutChapterPage for the text a chapter keeps beside its fields; the form and its
 * windows for units, allergens, diets and levels.
 * What it calls next: the texts of the website's own editor.
 *
 * Readers' pages use reader/LayoutWords.kt instead, whose names come from recipes.json. The two
 * differ in some languages, and a chapter's text must read the same whether the app or the website
 * wrote it.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.HowToTextWords
import tech.ghemotoc.core.rules.LayoutTextWords
import tech.ghemotoc.core.rules.MissingPart
import tech.ghemotoc.core.rules.RecipeTextWords
import tech.ghemotoc.core.rules.recipeUnits
import tech.ghemotoc.data.RECIPE_LAYOUT
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__howTo__checkLine
import tech.ghemotoc.ui.resources.editor__howTo__difficulty
import tech.ghemotoc.ui.resources.editor__howTo__hours
import tech.ghemotoc.ui.resources.editor__howTo__hoursAndMinutes
import tech.ghemotoc.ui.resources.editor__howTo__levels__advanced
import tech.ghemotoc.ui.resources.editor__howTo__levels__easy
import tech.ghemotoc.ui.resources.editor__howTo__levels__some_practice
import tech.ghemotoc.ui.resources.editor__howTo__makes
import tech.ghemotoc.ui.resources.editor__howTo__materials
import tech.ghemotoc.ui.resources.editor__howTo__minutes
import tech.ghemotoc.ui.resources.editor__howTo__missing__difficulty
import tech.ghemotoc.ui.resources.editor__howTo__missing__materials
import tech.ghemotoc.ui.resources.editor__howTo__missing__safety_notes
import tech.ghemotoc.ui.resources.editor__howTo__missing__steps
import tech.ghemotoc.ui.resources.editor__howTo__missing__time
import tech.ghemotoc.ui.resources.editor__howTo__safetyNotes
import tech.ghemotoc.ui.resources.editor__howTo__steps
import tech.ghemotoc.ui.resources.editor__howTo__storyBehind
import tech.ghemotoc.ui.resources.editor__howTo__time
import tech.ghemotoc.ui.resources.editor__howTo__tools
import tech.ghemotoc.ui.resources.editor__recipe__allergens__celery
import tech.ghemotoc.ui.resources.editor__recipe__allergens__crustaceans
import tech.ghemotoc.ui.resources.editor__recipe__allergens__eggs
import tech.ghemotoc.ui.resources.editor__recipe__allergens__fish
import tech.ghemotoc.ui.resources.editor__recipe__allergens__gluten
import tech.ghemotoc.ui.resources.editor__recipe__allergens__lupin
import tech.ghemotoc.ui.resources.editor__recipe__allergens__milk
import tech.ghemotoc.ui.resources.editor__recipe__allergens__molluscs
import tech.ghemotoc.ui.resources.editor__recipe__allergens__mustard
import tech.ghemotoc.ui.resources.editor__recipe__allergens__nuts
import tech.ghemotoc.ui.resources.editor__recipe__allergens__peanuts
import tech.ghemotoc.ui.resources.editor__recipe__allergens__sesame
import tech.ghemotoc.ui.resources.editor__recipe__allergens__soya
import tech.ghemotoc.ui.resources.editor__recipe__allergens__sulphites
import tech.ghemotoc.ui.resources.editor__recipe__contains
import tech.ghemotoc.ui.resources.editor__recipe__cook
import tech.ghemotoc.ui.resources.editor__recipe__diets__gluten_free
import tech.ghemotoc.ui.resources.editor__recipe__diets__vegan
import tech.ghemotoc.ui.resources.editor__recipe__diets__vegetarian
import tech.ghemotoc.ui.resources.editor__recipe__ingredients
import tech.ghemotoc.ui.resources.editor__recipe__minutes
import tech.ghemotoc.ui.resources.editor__recipe__missing__ingredients
import tech.ghemotoc.ui.resources.editor__recipe__missing__serves
import tech.ghemotoc.ui.resources.editor__recipe__missing__steps
import tech.ghemotoc.ui.resources.editor__recipe__missing__time
import tech.ghemotoc.ui.resources.editor__recipe__prep
import tech.ghemotoc.ui.resources.editor__recipe__rest
import tech.ghemotoc.ui.resources.editor__recipe__servesAmount
import tech.ghemotoc.ui.resources.editor__recipe__steps
import tech.ghemotoc.ui.resources.editor__recipe__storyBehind
import tech.ghemotoc.ui.resources.editor__recipe__tips
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__cup
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__dl
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__g
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__kg
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__l
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__ml
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__piece
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__tbsp
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__to_taste
import tech.ghemotoc.ui.resources.editor__recipe__unitNames__tsp
import tech.ghemotoc.ui.resources.editor__recipe__units__cup
import tech.ghemotoc.ui.resources.editor__recipe__units__dl
import tech.ghemotoc.ui.resources.editor__recipe__units__g
import tech.ghemotoc.ui.resources.editor__recipe__units__kg
import tech.ghemotoc.ui.resources.editor__recipe__units__l
import tech.ghemotoc.ui.resources.editor__recipe__units__ml
import tech.ghemotoc.ui.resources.editor__recipe__units__piece
import tech.ghemotoc.ui.resources.editor__recipe__units__tbsp
import tech.ghemotoc.ui.resources.editor__recipe__units__to_taste
import tech.ghemotoc.ui.resources.editor__recipe__units__tsp
import tech.ghemotoc.ui.story.interfaceLanguage

/** Stands for a number or a word that is filled in later; no text of the app holds these. */
private const val FIRST = "\u0001"
private const val SECOND = "\u0002"

private const val MINUTES_IN_HOUR = 60

/** The words of the chapter's text for [layout]. */
@Composable
internal fun layoutTextWords(layout: String): LayoutTextWords = if (layout == RECIPE_LAYOUT) recipeTextWords() else howToTextWords()

@Composable
private fun recipeTextWords(): RecipeTextWords {
    val language = interfaceLanguage()
    val minutes = stringResource(Res.string.editor__recipe__minutes, FIRST)
    val units = recipeUnits.associateWith { unit -> unitSign(unit)?.let { stringResource(it) } ?: unit }
    val allergens = RecipeFields.AllergensItem.entries.associateWith { stringResource(allergenName(it)) }
    val diets = RecipeFields.DietItem.entries.associateWith { stringResource(dietName(it)) }
    return RecipeTextWords(
        language = language,
        serves = stringResource(Res.string.editor__recipe__servesAmount),
        prep = stringResource(Res.string.editor__recipe__prep),
        cook = stringResource(Res.string.editor__recipe__cook),
        rest = stringResource(Res.string.editor__recipe__rest),
        ingredients = stringResource(Res.string.editor__recipe__ingredients),
        steps = stringResource(Res.string.editor__recipe__steps),
        tips = stringResource(Res.string.editor__recipe__tips),
        storyBehind = stringResource(Res.string.editor__recipe__storyBehind),
        contains = stringResource(Res.string.editor__recipe__contains),
        minutes = { minutes.replace(FIRST, "$it") },
        // One the writer typed on the website stays as it is.
        unit = { units[it] ?: it },
        tick = { wordsInSentence((allergens[it] ?: diets[it]).orEmpty(), language) },
    )
}

@Composable
private fun howToTextWords(): HowToTextWords {
    val levels = HowToFields.Difficulty.entries.associateWith { stringResource(levelName(it)) }
    val check = stringResource(Res.string.editor__howTo__checkLine, FIRST)
    return HowToTextWords(
        language = interfaceLanguage(),
        difficulty = stringResource(Res.string.editor__howTo__difficulty),
        time = stringResource(Res.string.editor__howTo__time),
        makes = stringResource(Res.string.editor__howTo__makes),
        materials = stringResource(Res.string.editor__howTo__materials),
        tools = stringResource(Res.string.editor__howTo__tools),
        safetyNotes = stringResource(Res.string.editor__howTo__safetyNotes),
        steps = stringResource(Res.string.editor__howTo__steps),
        storyBehind = stringResource(Res.string.editor__howTo__storyBehind),
        level = { levels.getValue(it) },
        duration = durationWords(),
        check = { check.replace(FIRST, it) },
    )
}

/** Writes "2 h 30 min" for a number of minutes. */
@Composable
private fun durationWords(): (Int) -> String {
    val minutes = stringResource(Res.string.editor__howTo__minutes, FIRST)
    val hours = stringResource(Res.string.editor__howTo__hours, FIRST)
    val both = stringResource(Res.string.editor__howTo__hoursAndMinutes, FIRST, SECOND)
    return { total ->
        val whole = total / MINUTES_IN_HOUR
        val rest = total % MINUTES_IN_HOUR
        when {
            whole == 0 -> minutes.replace(FIRST, "$rest")
            rest == 0 -> hours.replace(FIRST, "$whole")
            else -> both.replace(FIRST, "$whole").replace(SECOND, "$rest")
        }
    }
}

/** Words as they stand inside a sentence: small, but in German a noun keeps its capital (the website's wordInSentence.ts). */
internal fun wordsInSentence(words: String, language: String): String = if (language == "de") words else words.lowercase()

/** "Gluten, eggs, milk": the first word as it is, the others inside the sentence. */
@Composable
internal fun wordsInRow(names: List<StringResource>): String {
    val language = interfaceLanguage()
    return names.map { stringResource(it) }
        .mapIndexed { index, name -> if (index == 0) name else wordsInSentence(name, language) }
        .joinToString(", ")
}

/** The short sign of a unit, as it stands in the chapter; null for one the writer typed. */
private fun unitSign(unit: String): StringResource? = when (unit) {
    "g" -> Res.string.editor__recipe__units__g
    "kg" -> Res.string.editor__recipe__units__kg
    "ml" -> Res.string.editor__recipe__units__ml
    "dl" -> Res.string.editor__recipe__units__dl
    "l" -> Res.string.editor__recipe__units__l
    "tsp" -> Res.string.editor__recipe__units__tsp
    "tbsp" -> Res.string.editor__recipe__units__tbsp
    "cup" -> Res.string.editor__recipe__units__cup
    "piece" -> Res.string.editor__recipe__units__piece
    "to_taste" -> Res.string.editor__recipe__units__to_taste
    else -> null
}

/** The full name of a unit, for the list to pick from: "grams (g)". */
internal fun unitName(unit: String): StringResource? = when (unit) {
    "g" -> Res.string.editor__recipe__unitNames__g
    "kg" -> Res.string.editor__recipe__unitNames__kg
    "ml" -> Res.string.editor__recipe__unitNames__ml
    "dl" -> Res.string.editor__recipe__unitNames__dl
    "l" -> Res.string.editor__recipe__unitNames__l
    "tsp" -> Res.string.editor__recipe__unitNames__tsp
    "tbsp" -> Res.string.editor__recipe__unitNames__tbsp
    "cup" -> Res.string.editor__recipe__unitNames__cup
    "piece" -> Res.string.editor__recipe__unitNames__piece
    "to_taste" -> Res.string.editor__recipe__unitNames__to_taste
    else -> null
}

/** The name of a level. */
internal fun levelName(level: HowToFields.Difficulty): StringResource = when (level) {
    HowToFields.Difficulty.EASY -> Res.string.editor__howTo__levels__easy
    HowToFields.Difficulty.SOME_PRACTICE -> Res.string.editor__howTo__levels__some_practice
    HowToFields.Difficulty.ADVANCED -> Res.string.editor__howTo__levels__advanced
}

/** The name of a diet. */
internal fun dietName(diet: RecipeFields.DietItem): StringResource = when (diet) {
    RecipeFields.DietItem.VEGETARIAN -> Res.string.editor__recipe__diets__vegetarian
    RecipeFields.DietItem.VEGAN -> Res.string.editor__recipe__diets__vegan
    RecipeFields.DietItem.GLUTEN_FREE -> Res.string.editor__recipe__diets__gluten_free
}

/** The name of an allergen (the EU's fourteen, Regulation 1169/2011, Annex II). */
internal fun allergenName(allergen: RecipeFields.AllergensItem): StringResource = when (allergen) {
    RecipeFields.AllergensItem.CELERY -> Res.string.editor__recipe__allergens__celery
    RecipeFields.AllergensItem.GLUTEN -> Res.string.editor__recipe__allergens__gluten
    RecipeFields.AllergensItem.CRUSTACEANS -> Res.string.editor__recipe__allergens__crustaceans
    RecipeFields.AllergensItem.EGGS -> Res.string.editor__recipe__allergens__eggs
    RecipeFields.AllergensItem.FISH -> Res.string.editor__recipe__allergens__fish
    RecipeFields.AllergensItem.LUPIN -> Res.string.editor__recipe__allergens__lupin
    RecipeFields.AllergensItem.MILK -> Res.string.editor__recipe__allergens__milk
    RecipeFields.AllergensItem.MOLLUSCS -> Res.string.editor__recipe__allergens__molluscs
    RecipeFields.AllergensItem.MUSTARD -> Res.string.editor__recipe__allergens__mustard
    RecipeFields.AllergensItem.NUTS -> Res.string.editor__recipe__allergens__nuts
    RecipeFields.AllergensItem.PEANUTS -> Res.string.editor__recipe__allergens__peanuts
    RecipeFields.AllergensItem.SESAME -> Res.string.editor__recipe__allergens__sesame
    RecipeFields.AllergensItem.SOYA -> Res.string.editor__recipe__allergens__soya
    RecipeFields.AllergensItem.SULPHITES -> Res.string.editor__recipe__allergens__sulphites
}

/** The name of a part that must be filled in before publishing. */
internal fun missingName(part: MissingPart, isRecipe: Boolean): StringResource = when (part) {
    MissingPart.Serves -> Res.string.editor__recipe__missing__serves
    MissingPart.Difficulty -> Res.string.editor__howTo__missing__difficulty
    MissingPart.Time -> if (isRecipe) Res.string.editor__recipe__missing__time else Res.string.editor__howTo__missing__time
    MissingPart.Ingredients -> Res.string.editor__recipe__missing__ingredients
    MissingPart.Materials -> Res.string.editor__howTo__missing__materials
    MissingPart.Steps -> if (isRecipe) Res.string.editor__recipe__missing__steps else Res.string.editor__howTo__missing__steps
    MissingPart.SafetyNotes -> Res.string.editor__howTo__missing__safety_notes
}
