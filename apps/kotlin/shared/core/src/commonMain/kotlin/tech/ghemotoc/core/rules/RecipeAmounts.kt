/*
 * A recipe's sums: amounts that follow the servings, and how an amount and a time are written
 * (S1-E16-26 port of src/lib/recipe-amounts.ts and of the larger units in recipeReading.ts).
 *
 * Who calls it: the recipe pages in :shared:ui, and the pages where a recipe or a how-to is written,
 * which read a typed amount with parseQuantity() and parseMinutes() (S1-E16-44).
 * What it calls next: groupedNumber() and decimalText() for each language's marks.
 * contracts/rule-cases/recipe-amounts.json holds the cases the website and this file both pass;
 * change the website first, then here.
 */
package tech.ghemotoc.core.rules

import kotlin.math.floor
import kotlin.math.pow

/** The fewest and the most servings a reader can pick. */
const val LOWEST_SERVINGS: Int = 1
const val HIGHEST_SERVINGS: Int = 99

/** From this many grams or milliliters an amount is written in the larger unit. */
private const val LARGER_UNIT_FROM = 1000

/** The larger unit of each small one. */
private val largerUnits = mapOf("g" to "kg", "ml" to "l")

private const val MINUTES_IN_HOUR = 60
private const val MINUTES_IN_DAY = 1440

/** Lifts a number that a computer keeps a hair too low, such as 1.15, so that it rounds as written. */
private const val HAIR = 1e-9

/** "2", "1.5" or "1,5". */
private val plainNumber = Regex("[0-9]+(?:[.,][0-9]+)?")

/** "1/2" or "1 1/2". */
private val fraction = Regex("(?:([0-9]+)\\s+)?([0-9]+)/([0-9]+)")

private val wholeNumber = Regex("[0-9]+")

/**
 * An amount with its unit.
 *
 * @property quantity null for "to taste" or a plain "salt".
 * @property unit one of the editor's units, the writer's own word, or null.
 */
data class RecipeAmount(val quantity: Double?, val unit: String?)

/** A time split for its words. */
data class TimeParts(val days: Int, val hours: Int, val minutes: Int)

/**
 * An amount for the servings the reader picked.
 *
 * @param recipeServes how many the recipe is written for; 0 when the writer didn't say, which
 *   leaves every amount as it is.
 */
fun scaleQuantity(quantity: Double?, recipeServes: Double, chosenServes: Double): Double? {
    if (quantity == null || recipeServes <= 0) return quantity
    return quantity * chosenServes / recipeServes
}

/** The same amount in kilograms or liters from 1000 grams or milliliters. */
fun inLargerUnit(amount: RecipeAmount): RecipeAmount {
    val larger = largerUnits[amount.unit]
    val quantity = amount.quantity
    if (larger == null || quantity == null || quantity < LARGER_UNIT_FROM) return amount
    return RecipeAmount(quantity / LARGER_UNIT_FROM, larger)
}

/** Whole servings from 1 to 99. */
fun clampServings(value: Double): Int = floor(value + 0.5).toInt().coerceIn(LOWEST_SERVINGS, HIGHEST_SERVINGS)

/**
 * An amount as a cook reads it: no decimals from 10, one from 1 and two under 1, with the
 * language's own marks ("1,200" and "0.25" in English, "1.200" and "0,25" in Romanian).
 */
fun formatQuantity(quantity: Double, language: String): String {
    // Step 1: round to what a cook can measure, in whole tenths or hundredths.
    val digits = if (quantity >= 10) 0 else if (quantity >= 1) 1 else 2
    val scale = 10.0.pow(digits)
    val rounded = floor(quantity * scale + 0.5 + HAIR).toLong()
    // Step 2: the whole number, in groups of three.
    val whole = groupedNumber((rounded / scale.toLong()).toInt(), language)
    // Step 3: the decimals, without zeros at the end.
    val rest = (rounded % scale.toLong()).toString().padStart(digits, '0').trimEnd('0')
    if (rest.isEmpty()) return whole
    return whole + decimalText(".$rest", language)
}

/** Splits [totalMinutes] into days, hours and minutes. */
fun timeParts(totalMinutes: Int): TimeParts = TimeParts(
    days = totalMinutes / MINUTES_IN_DAY,
    hours = totalMinutes % MINUTES_IN_DAY / MINUTES_IN_HOUR,
    minutes = totalMinutes % MINUTES_IN_HOUR,
)

/** The amount a writer typed ("2", "1,5" or "1 1/2"); null when it is empty, zero or no number. */
fun parseQuantity(typed: String): Double? {
    val text = typed.trim()
    if (plainNumber.matches(text)) return text.replace(',', '.').toDouble().takeIf { it > 0 }
    val (whole, above, below) = fraction.matchEntire(text)?.destructured ?: return null
    if (below.toDouble() == 0.0) return null
    val value = (whole.toDoubleOrNull() ?: 0.0) + above.toDouble() / below.toDouble()
    return value.takeIf { it > 0 }
}

/** The whole minutes a writer typed; null when it is empty or no whole number. A number too long to be true is the highest one. */
fun parseMinutes(typed: String): Int? {
    val text = typed.trim()
    if (!wholeNumber.matches(text)) return null
    return text.toIntOrNull() ?: Int.MAX_VALUE
}
