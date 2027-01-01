/*
 * A recipe or a how-to written out as the chapter's text (S1-E16-44 port of recipeMarkdown.ts,
 * howToMarkdown.ts and layoutPictureMarkdown.ts in src/features/writing/lib/).
 *
 * Why: a chapter keeps its text beside its fields. For a recipe that text is the recipe itself, so
 * publishing, the word count, search and downloads work without knowing about recipes, and a recipe
 * that becomes prose again keeps every word.
 * Who calls it: the pages in :shared:ui (ui/recipes), at every change.
 * What it calls next: escapedForMarkdown(), so a writer's words never turn into formatting.
 * contracts/rule-cases/recipe-writing.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

import tech.ghemotoc.core.api.HowToFields

private const val BLOCK_GAP = "\n\n"
private const val FACT_GAP = " · "

/** The words of a text, in the language of the app. */
sealed interface LayoutTextWords {
    /** The language, for numbers ("0,5" in Romanian). */
    val language: String
    val steps: String
    val storyBehind: String
}

/**
 * The words of a recipe.
 *
 * @property minutes "12 min" for a number of minutes.
 * @property unit a unit as readers see it; one the writer typed comes back as it is.
 * @property tick an allergen or a diet by its stored name, as it stands inside a sentence.
 */
class RecipeTextWords(
    override val language: String,
    val serves: String,
    val prep: String,
    val cook: String,
    val rest: String,
    val ingredients: String,
    override val steps: String,
    val tips: String,
    override val storyBehind: String,
    val contains: String,
    val minutes: (Int) -> String,
    val unit: (String) -> String,
    val tick: (Enum<*>) -> String,
) : LayoutTextWords

/**
 * The words of a how-to.
 *
 * @property duration "2 h 30 min" for a number of minutes.
 * @property check "Check: the seam lies flat" for a step's check line.
 */
class HowToTextWords(
    override val language: String,
    val difficulty: String,
    val time: String,
    val makes: String,
    val materials: String,
    val tools: String,
    val safetyNotes: String,
    override val steps: String,
    override val storyBehind: String,
    val level: (HowToFields.Difficulty) -> String,
    val duration: (Int) -> String,
    val check: (String) -> String,
) : LayoutTextWords

/** The recipe in the order readers meet it; empty when nothing is filled in. */
fun recipeText(recipe: RecipeDraft, words: RecipeTextWords): String {
    val draft = recipe.tidied()
    val blocks = buildList {
        addAll(photoBlock(draft.photo))
        addAll(line(recipeFacts(draft, words)))
        addAll(ingredientBlocks(draft, words))
        addAll(stepBlocks(draft, words.steps) { step -> step.timerMinutes?.let(words.minutes) })
        addAll(listBlocks(words.tips, draft.lines))
        addAll(textBlocks(words.storyBehind, draft.storyBehind))
        addAll(line(ticks(draft, words)))
    }
    return blocks.joinToString(BLOCK_GAP)
}

/** The how-to in the order readers meet it, its safety notes before the steps. */
fun howToText(howTo: HowToDraft, words: HowToTextWords): String {
    val draft = howTo.tidied()
    val facts = listOfNotNull(
        draft.difficulty?.let { "${words.difficulty} ${words.level(it)}" },
        draft.totalMinutes?.let { "${words.time} ${words.duration(it)}" },
        draft.makes.takeIf { it.isNotEmpty() }?.let { "${words.makes} $it" },
    )
    val blocks = buildList {
        addAll(photoBlock(draft.photo))
        addAll(line(facts))
        addAll(listBlocks(words.materials, draft.amounts.map { amountLine(it, words.language) { unit -> unit } }))
        addAll(listBlocks(words.tools, draft.lines))
        addAll(textBlocks(words.safetyNotes, draft.safetyNotes))
        addAll(stepBlocks(draft, words.steps) { step -> step.check?.let(words.check) })
        addAll(textBlocks(words.storyBehind, draft.storyBehind))
    }
    return blocks.joinToString(BLOCK_GAP)
}

/** "Serves 4 people", "Prep 30 min". */
private fun recipeFacts(draft: RecipeDraft, words: RecipeTextWords): List<String> {
    val serves = draft.servesAmount?.let { "${words.serves} ${formatQuantity(it, words.language)} ${draft.servesUnit}".trim() }
    return listOfNotNull(
        serves,
        draft.prepMinutes?.let { "${words.prep} ${words.minutes(it)}" },
        draft.cookMinutes?.let { "${words.cook} ${words.minutes(it)}" },
        draft.restMinutes?.let { "${words.rest} ${words.minutes(it)}" },
    )
}

/** "Contains: gluten, eggs" and each diet: only what the writer ticked. */
private fun ticks(draft: RecipeDraft, words: RecipeTextWords): List<String> {
    val contains = draft.allergens.takeIf { it.isNotEmpty() }?.joinToString(", ") { words.tick(it) }
    return listOfNotNull(contains?.let { "${words.contains}: $it" }) + draft.diet.map { words.tick(it) }
}

/** Facts on one line, or nothing. */
private fun line(facts: List<String>): List<String> =
    if (facts.isEmpty()) emptyList() else listOf(written(facts.joinToString(FACT_GAP)))

/** The groups' names as small headings, their rows as lists. */
private fun ingredientBlocks(draft: RecipeDraft, words: RecipeTextWords): List<String> {
    if (draft.amounts.isEmpty()) return emptyList()
    val blocks = mutableListOf("## ${written(words.ingredients)}")
    val list = mutableListOf<String>()
    fun closeList() {
        if (list.isNotEmpty()) blocks += list.joinToString("\n")
        list.clear()
    }
    for (row in draft.amounts) {
        val heading = row.heading
        if (heading == null) {
            list += "- ${written(amountLine(row, words.language, words.unit))}"
        } else {
            closeList()
            blocks += "### ${written(heading)}"
        }
    }
    closeList()
    return blocks
}

/** "500 g floury potatoes (boiled)". */
fun amountLine(row: AmountRow, language: String, unitWord: (String) -> String): String = listOfNotNull(
    row.quantity?.let { formatQuantity(it, language) },
    row.unit?.let(unitWord),
    row.item,
    row.note?.let { "($it)" },
).joinToString(" ")

/**
 * The numbered steps. A picture stands on a line of its own after its step and ends the list; the
 * next list goes on with its own number, so the numbers stay right.
 */
private fun stepBlocks(draft: LayoutDraft, heading: String, extra: (StepRow) -> String?): List<String> {
    if (draft.steps.isEmpty()) return emptyList()
    val blocks = mutableListOf("## ${written(heading)}")
    val list = mutableListOf<String>()
    fun closeList() {
        if (list.isNotEmpty()) blocks += list.joinToString("\n")
        list.clear()
    }
    draft.steps.forEachIndexed { index, step ->
        val words = written(listOfNotNull(step.text, extra(step)?.let { "($it)" }).joinToString(" "))
        if (words.isNotEmpty()) list += "${index + 1}. $words"
        val photo = photoBlock(step.photo)
        if (photo.isNotEmpty()) {
            closeList()
            blocks += photo
        }
    }
    closeList()
    return blocks
}

/** A heading and a list, or nothing for an empty one. */
private fun listBlocks(heading: String, lines: List<String>): List<String> =
    if (lines.isEmpty()) emptyList() else listOf("## ${written(heading)}", lines.joinToString("\n") { "- ${written(it)}" })

/** A heading and the paragraphs of a longer text, or nothing when it is empty. */
private fun textBlocks(heading: String, text: String): List<String> {
    val paragraphs = paragraphsOnOneLine(text).map { written(it) }
    return if (paragraphs.isEmpty()) emptyList() else listOf("## ${written(heading)}") + paragraphs
}

private fun photoBlock(photo: LayoutPhoto?): List<String> = listOfNotNull(photo?.let { pictureMarkdown(it.id, it.alt) })

/** A writer's words on one line, as words. */
private fun written(text: String): String = escapedForMarkdown(onOneLine(text), startsLine = true)
