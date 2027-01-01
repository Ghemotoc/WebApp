/*
 * The row of a recipe or a how-to that is open for writing: an ingredient or a material, a group's
 * name, a step, or a tip or a tool (S1-E16-44; boards D26b and D26c of 28 Dec 2026).
 * Who calls it: LayoutPage makes one, and RowFields.kt types into it.
 * What it calls next: the rows in LayoutDrafts.kt.
 *
 * What is typed stays here until the writer presses Done, so the cross leaves the row as it was.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import tech.ghemotoc.core.rules.AmountRow
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.LayoutPhoto
import tech.ghemotoc.core.rules.StepRow
import tech.ghemotoc.core.rules.formatQuantity
import tech.ghemotoc.core.rules.parseMinutes
import tech.ghemotoc.core.rules.parseQuantity

/** The three lists of the page. [Lines] are a recipe's tips or a how-to's tools. */
enum class RowList { Amounts, Steps, Lines }

/**
 * An open row.
 *
 * @param index its place in the list; for a new row the place it will get.
 * @property isNew true while the list doesn't have it yet.
 */
@Stable
sealed class OpenRow(val list: RowList, index: Int, val isNew: Boolean) {
    var index: Int by mutableIntStateOf(index)

    /** True once Done was pressed while something in it can't be kept. */
    var showsProblem: Boolean by mutableStateOf(false)

    /** True while nothing is written in it. */
    abstract val isBlank: Boolean

    /** False while something in it can't be kept as it is. */
    open val canBeKept: Boolean get() = true
}

/** An ingredient or a material. @param language how its amount is written. */
class OpenAmount(index: Int, isNew: Boolean, private val row: AmountRow, language: String) :
    OpenRow(RowList.Amounts, index, isNew) {
    private val firstAmount = row.quantity?.let { formatQuantity(it, language) }.orEmpty()
    var amount: String by mutableStateOf(firstAmount)
    var unit: String? by mutableStateOf(row.unit)
    var item: String by mutableStateOf(row.item.orEmpty())
    var note: String by mutableStateOf(row.note.orEmpty())

    // An amount nobody touched stays exact: "0.33" on screen may be a third in the account.
    private val quantity: Double?
        get() = if (amount == firstAmount) row.quantity else parseQuantity(amount)?.takeIf { it in LayoutLimits.quantities }

    /** True while the amount is no number the database takes. */
    val isAmountWrong: Boolean get() = amount.isNotBlank() && quantity == null

    // A unit alone says nothing.
    override val isBlank: Boolean get() = amount.isBlank() && item.isBlank() && note.isBlank()
    override val canBeKept: Boolean get() = !isAmountWrong

    /** The row as the account keeps it, so an opened and unchanged row is the same row. */
    fun toRow(): AmountRow = AmountRow(null, quantity, unit, item, note).let { it.tidied() ?: it }
}

/** The name of a group of ingredients. */
class OpenHeading(index: Int, isNew: Boolean, first: String) : OpenRow(RowList.Amounts, index, isNew) {
    var name: String by mutableStateOf(first)
    override val isBlank: Boolean get() = name.isBlank()

    /** The same for a group's name. */
    fun toRow() = AmountRow(heading = name.trim())
}

/** A step. */
class OpenStep(index: Int, isNew: Boolean, row: StepRow) : OpenRow(RowList.Steps, index, isNew) {
    var text: String by mutableStateOf(row.text)
    var timer: String by mutableStateOf(row.timerMinutes?.toString().orEmpty())
    var check: String by mutableStateOf(row.check.orEmpty())
    var photo: LayoutPhoto? by mutableStateOf(row.photo)

    override val isBlank: Boolean get() = text.isBlank() && timer.isBlank() && check.isBlank() && photo == null

    /** A step needs words; a new one with nothing in it is simply left out. */
    override val canBeKept: Boolean get() = text.isNotBlank() || (isNew && isBlank)

    /** The same for a step. */
    fun toRow(): StepRow = StepRow(text, parseMinutes(timer)?.coerceAtMost(LayoutLimits.RECIPE_MINUTES), check, photo).let { it.tidied() ?: it }
}

/** A tip or a tool. */
class OpenLine(index: Int, isNew: Boolean, first: String) : OpenRow(RowList.Lines, index, isNew) {
    var text: String by mutableStateOf(first)
    override val isBlank: Boolean get() = text.isBlank()
}
