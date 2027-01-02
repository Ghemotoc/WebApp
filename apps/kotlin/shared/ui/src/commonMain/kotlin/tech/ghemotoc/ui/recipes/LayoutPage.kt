/*
 * What the page of a recipe or a how-to holds while it is written (S1-E16-44; the website's
 * useRecipeFields.ts and useHowToFields.ts).
 * Who calls it: ChapterEditorViewModel keeps one while the phone turns; the form and its windows
 * read and change it.
 * What it calls next: the draft in LayoutDrafts.kt; every change goes to ChapterSaver as the
 * chapter's fields and as the text written out from them.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import tech.ghemotoc.core.rules.AmountRow
import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.HowToTextWords
import tech.ghemotoc.core.rules.LayoutDraft
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.LayoutTextWords
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.core.rules.RecipeTextWords
import tech.ghemotoc.core.rules.StartFromText
import tech.ghemotoc.core.rules.StepRow
import tech.ghemotoc.core.rules.formatQuantity
import tech.ghemotoc.core.rules.howToMinutes
import tech.ghemotoc.core.rules.howToText
import tech.ghemotoc.core.rules.moved
import tech.ghemotoc.core.rules.parseMinutes
import tech.ghemotoc.core.rules.parseQuantity
import tech.ghemotoc.core.rules.recipeText
import tech.ghemotoc.core.rules.startFromParagraphs
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.data.fieldsOf
import tech.ghemotoc.data.writtenInFields
import tech.ghemotoc.ui.write.wordCount

/** A number that is typed on the page itself. */
enum class NumberField { Serves, Prep, Cook, Rest, Hours, Minutes }

/** The longest number a field takes, "1 1/2" and "525600" included. */
private const val LONGEST_NUMBER = 10

private const val MINUTES_IN_HOUR = 60

/**
 * The page.
 *
 * @param chapter the title, the text and the fields as they are kept.
 * @param stored the draft in those fields.
 * @property textWords the words the text is written with, in the language of the app.
 * @param onChange told at every change what the chapter holds now.
 */
@Stable
class LayoutPage(
    chapter: ChapterWords,
    stored: LayoutDraft,
    var textWords: LayoutTextWords,
    private val onChange: (ChapterWords) -> Unit,
) {
    /** A chapter that was written as a text: its paragraphs are the first steps. */
    private val start: StartFromText? = startOf(chapter.body, stored)

    var title: String by mutableStateOf(chapter.title)
        private set

    var draft: LayoutDraft by mutableStateOf(
        if (start == null) stored else stored.with(photo = start.photo, steps = start.steps),
    )
        private set

    val isRecipe: Boolean get() = draft is RecipeDraft

    /** True when the paragraphs of a text became the steps, so the writer should look at each. */
    val isFromText: Boolean = start != null && start.steps.isNotEmpty()

    /** The row being written, or null. */
    var open: OpenRow? by mutableStateOf(null)
        private set

    /** True while "Allergens and diet" is open. */
    var isPickingContains: Boolean by mutableStateOf(false)

    /** The photos of the page and their windows. */
    val photos = LayoutPhotos(this)

    /** How often Publish was refused because something is missing; 0 before the first time. */
    var refusals: Int by mutableIntStateOf(0)
        private set

    private val numbers = mutableStateMapOf<NumberField, String>().apply { putAll(numbersOf(draft)) }

    /** The number in [field] as it was typed. */
    fun numberIn(field: NumberField): String = numbers[field].orEmpty()

    /** Something is typed in Serves that is no number of servings. */
    val isServesWrong: Boolean get() = numberIn(NumberField.Serves).isNotBlank() && (draft as? RecipeDraft)?.servesAmount == null

    /** Saves the steps that came from a text, once, when the page opens. */
    fun saveStart() {
        if (start != null) tell()
    }

    /** The writer changed the title. A title is one line. */
    fun typeTitle(typed: String) {
        val oneLine = typed.replace('\n', ' ')
        if (oneLine == title) return
        title = oneLine
        tell()
    }

    /** The writer typed in [field]. What can't be read counts as empty, and the field keeps it. */
    fun typeNumber(field: NumberField, typed: String) {
        numbers[field] = typed.take(LONGEST_NUMBER)
        change(withNumbers(draft))
    }

    /** Puts [next] in the place of the draft. */
    fun change(next: LayoutDraft) {
        if (next == draft) return
        draft = next
        tell()
    }

    /** The words the writer typed in the fields, for the writing timer. */
    fun countWords(): Int = wordCount(writtenInFields(fieldsOf(draft)))

    private fun tell() = onChange(ChapterWords(title, textOf(draft), fieldsOf(draft)))

    // ---- The rows ----

    /** Opens the row at [index]; an open one is kept first, and stays open when it can't be. */
    fun openRow(list: RowList, index: Int) {
        val before = open
        if (before?.list == list && before.index == index && !before.isNew) return
        // An open row that was emptied leaves the list, so the rows after it move up.
        val sizeBefore = sizeOf(list)
        if (!keepOpenRow()) return
        // A new row that was kept took the place of the one at its index.
        val hasMoved = before?.list == list && (before.index < index || before.isNew && before.index == index)
        val place = if (hasMoved) index + sizeOf(list) - sizeBefore else index
        open = when (list) {
            RowList.Amounts -> draft.amounts.getOrNull(place)?.let { row ->
                val heading = row.heading
                if (heading == null) OpenAmount(place, false, row, textWords.language) else OpenHeading(place, false, heading)
            }
            RowList.Steps -> draft.steps.getOrNull(place)?.let { OpenStep(place, false, it) }
            RowList.Lines -> draft.lines.getOrNull(place)?.let { OpenLine(place, false, it) }
        }
    }

    /** Opens a new row at the end of [list]. @param isHeading a group's name instead of an ingredient. */
    fun addRow(list: RowList, isHeading: Boolean = false) {
        if (keepOpenRow()) openNew(list, sizeOf(list), isHeading)
    }

    private fun openNew(list: RowList, index: Int, isHeading: Boolean) {
        if (!hasRoomIn(list)) return
        open = when (list) {
            RowList.Amounts -> if (isHeading) OpenHeading(index, true, "") else OpenAmount(index, true, AmountRow(), textWords.language)
            RowList.Steps -> OpenStep(index, true, StepRow())
            RowList.Lines -> OpenLine(index, true, "")
        }
    }

    /** Whether the database takes one more row in [list]. */
    fun hasRoomIn(list: RowList): Boolean = sizeOf(list) < when (list) {
        RowList.Amounts -> LayoutLimits.AMOUNT_ROWS
        RowList.Steps -> LayoutLimits.STEPS
        RowList.Lines -> if (draft is RecipeDraft) LayoutLimits.TIPS else LayoutLimits.TOOLS
    }

    private fun sizeOf(list: RowList): Int = when (list) {
        RowList.Amounts -> draft.amounts.size
        RowList.Steps -> draft.steps.size
        RowList.Lines -> draft.lines.size
    }

    /** Done: the row goes on the page. It stays open while something in it can't be kept. */
    fun finishRow() {
        keepOpenRow()
    }

    /** Keeps the row and opens a new one of its kind under it; an empty new row stays as it is. */
    fun addAnother() {
        val row = open ?: return
        if (row.isNew && row.isBlank || !keepOpenRow()) return
        openNew(row.list, if (row.isBlank) row.index else row.index + 1, row is OpenHeading)
    }

    /** The cross: what was typed in the row is forgotten. */
    fun leaveRow() {
        open = null
    }

    /** @return true when no row is open any more. */
    private fun keepOpenRow(): Boolean {
        val row = open ?: return true
        if (!row.canBeKept) {
            row.showsProblem = true
            return false
        }
        open = null
        change(
            when (row) {
                is OpenAmount -> draft.with(amounts = draft.amounts.with(row, row.toRow()))
                is OpenHeading -> draft.with(amounts = draft.amounts.with(row, row.toRow()))
                is OpenStep -> draft.with(steps = draft.steps.with(row, row.toRow()))
                is OpenLine -> draft.with(lines = draft.lines.with(row, row.text.trim()))
            },
        )
        return true
    }

    /** Moves a row up (-1) or down (1). */
    fun moveRow(list: RowList, index: Int, by: Int) {
        val target = index + by
        if (target !in 0..<sizeOf(list)) return
        change(
            when (list) {
                RowList.Amounts -> draft.with(amounts = draft.amounts.moved(index, by))
                RowList.Steps -> draft.with(steps = draft.steps.moved(index, by))
                RowList.Lines -> draft.with(lines = draft.lines.moved(index, by))
            },
        )
        // The open row keeps to its own words, whichever of the two it is.
        val row = open?.takeIf { it.list == list && !it.isNew } ?: return
        if (row.index == index) row.index = target else if (row.index == target) row.index = index
    }

    /** Takes a row off the page. */
    fun removeRow(list: RowList, index: Int) {
        change(
            when (list) {
                RowList.Amounts -> draft.with(amounts = draft.amounts.without(index))
                RowList.Steps -> draft.with(steps = draft.steps.without(index))
                RowList.Lines -> draft.with(lines = draft.lines.without(index))
            },
        )
        val row = open?.takeIf { it.list == list } ?: return
        if (row.index == index && !row.isNew) open = null else if (row.index > index) row.index -= 1
    }

    // ---- Publishing ----

    /** Publish was pressed. @return false when something is missing; the page then says what. */
    fun isReady(): Boolean {
        if (!keepOpenRow()) return false
        val isReady = draft.missing.isEmpty() && draft.emptySteps.isEmpty()
        if (!isReady) refusals += 1
        return isReady
    }

    // ---- Reading and writing the draft ----

    private fun textOf(draft: LayoutDraft): String = when (draft) {
        is RecipeDraft -> recipeText(draft, textWords as RecipeTextWords)
        is HowToDraft -> howToText(draft, textWords as HowToTextWords)
    }

    /**
     * The steps for a chapter that has a text and no fields yet.
     *
     * A recipe with only a tick in it ("Contains: gluten") also has a text, its own; that one isn't
     * a chapter somebody wrote.
     */
    private fun startOf(body: String, stored: LayoutDraft): StartFromText? {
        if (!stored.isEmpty || body.isBlank() || body == textOf(stored)) return null
        return startFromParagraphs(plainParagraphs(body)).takeIf { it.photo != null || it.steps.isNotEmpty() }
    }

    private fun numbersOf(draft: LayoutDraft): Map<NumberField, String> = when (draft) {
        is RecipeDraft -> mapOf(
            NumberField.Serves to draft.servesAmount?.let { formatQuantity(it, textWords.language) },
            NumberField.Prep to draft.prepMinutes?.toString(),
            NumberField.Cook to draft.cookMinutes?.toString(),
            NumberField.Rest to draft.restMinutes?.toString(),
        )
        is HowToDraft -> mapOf(
            NumberField.Hours to draft.totalMinutes?.let { "${it / MINUTES_IN_HOUR}" },
            NumberField.Minutes to draft.totalMinutes?.let { "${it % MINUTES_IN_HOUR}" },
        )
    }.mapValues { it.value.orEmpty() }

    private fun withNumbers(draft: LayoutDraft): LayoutDraft = when (draft) {
        is RecipeDraft -> draft.copy(
            servesAmount = parseQuantity(numberIn(NumberField.Serves))?.takeIf { it in LayoutLimits.servings },
            prepMinutes = recipeMinutes(NumberField.Prep),
            cookMinutes = recipeMinutes(NumberField.Cook),
            restMinutes = recipeMinutes(NumberField.Rest),
        )
        is HowToDraft -> draft.copy(
            totalMinutes = howToMinutes(parseMinutes(numberIn(NumberField.Hours)), parseMinutes(numberIn(NumberField.Minutes))),
        )
    }

    private fun recipeMinutes(field: NumberField): Int? = parseMinutes(numberIn(field))?.coerceAtMost(LayoutLimits.RECIPE_MINUTES)
}

/** The list with [value] in the place of [row]; an empty row leaves the list, and a new empty one never joins it. */
private fun <T> List<T>.with(row: OpenRow, value: T): List<T> = toMutableList().apply {
    if (!row.isNew) removeAt(row.index)
    if (!row.isBlank) add(row.index.coerceAtMost(size), value)
}

private fun <T> List<T>.without(index: Int): List<T> = filterIndexed { place, _ -> place != index }
