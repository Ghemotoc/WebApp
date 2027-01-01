/*
 * Writing a recipe and a how-to in the app (S1-E16-44; boards D26 to D27b), each checked by what
 * would be saved.
 */
package tech.ghemotoc.android.recipes

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.rules.AmountRow
import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.LayoutLimits
import tech.ghemotoc.core.rules.MissingPart
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.core.rules.StepRow
import tech.ghemotoc.ui.recipes.NumberField
import tech.ghemotoc.ui.recipes.OpenAmount
import tech.ghemotoc.ui.recipes.OpenHeading
import tech.ghemotoc.ui.recipes.OpenLine
import tech.ghemotoc.ui.recipes.OpenStep
import tech.ghemotoc.ui.recipes.RowList

private val BREAD = RecipeDraft(
    servesAmount = 8.0,
    prepMinutes = 20,
    amounts = listOf(AmountRow(quantity = 500.0, unit = "g", item = "flour"), AmountRow(item = "salt"), AmountRow(item = "water")),
    steps = listOf(StepRow("Mix."), StepRow("Knead.", timerMinutes = 10), StepRow("Bake.")),
)

class LayoutPageTest {
    @Test
    fun `opening a recipe saves nothing`() {
        val cook = Cook(BREAD)
        cook.page.saveStart()
        cook.page.openRow(RowList.Steps, 1)
        cook.page.finishRow()
        assertNull(cook.saved)
    }

    @Test
    fun `a new title is saved with the recipe`() {
        val cook = Cook(BREAD)
        cook.page.typeTitle("Rye\nbread")
        assertEquals("Rye bread", cook.saved?.title)
        assertEquals(BREAD, cook.recipe)
    }

    @Test
    fun `each change writes the text out too, for search and for older pages`() {
        val cook = Cook(BREAD)
        cook.page.typeNumber(NumberField.Cook, "45")
        assertEquals(45, cook.recipe.cookMinutes)
        assertTrue(cook.saved!!.body, "45 min" in cook.saved!!.body)
    }

    @Test
    fun `a number that can't be read stays in its field and is not saved`() {
        val cook = Cook(BREAD)
        cook.page.typeNumber(NumberField.Serves, "many")
        assertEquals("many", cook.page.numberIn(NumberField.Serves))
        assertTrue(cook.page.isServesWrong)
        assertNull(cook.recipe.servesAmount)
        cook.page.typeNumber(NumberField.Serves, "1 1/2")
        assertFalse(cook.page.isServesWrong)
        assertEquals(1.5, cook.recipe.servesAmount!!, 0.0)
    }

    @Test
    fun `Add another keeps the ingredient and opens a new one under it`() {
        val cook = Cook(BREAD)
        cook.page.openRow(RowList.Amounts, 0)
        cook.page.addAnother()
        assertNull(cook.saved)
        cook.open<OpenAmount>().run {
            assertTrue(isNew)
            amount = "1/2"
            unit = "tsp"
            item = "yeast"
        }
        cook.page.finishRow()
        assertEquals(listOf("flour", "yeast", "salt", "water"), cook.recipe.amounts.map { it.item })
        assertEquals(AmountRow(quantity = 0.5, unit = "tsp", item = "yeast"), cook.recipe.amounts[1])
        assertNull(cook.page.open)
    }

    @Test
    fun `an amount that is no number keeps the window open and says so`() {
        val cook = Cook(BREAD)
        cook.page.openRow(RowList.Amounts, 0)
        cook.open<OpenAmount>().amount = "a pinch"
        cook.page.finishRow()
        assertTrue(cook.page.open!!.showsProblem)
        cook.page.openRow(RowList.Steps, 0)
        assertEquals(RowList.Amounts, cook.page.open!!.list)
        assertNull(cook.saved)
    }

    @Test
    fun `an amount nobody touched stays exact`() {
        val third = 1.0 / 3
        val cook = Cook(BREAD.copy(amounts = listOf(AmountRow(quantity = third, unit = "cup", item = "oil"))))
        cook.page.openRow(RowList.Amounts, 0)
        cook.open<OpenAmount>().item = "olive oil"
        cook.page.finishRow()
        assertEquals(third, cook.recipe.amounts.single().quantity!!, 0.0)
    }

    @Test
    fun `the cross forgets what was typed in the row`() {
        val cook = Cook(BREAD)
        cook.page.openRow(RowList.Steps, 0)
        cook.open<OpenStep>().text = "Something else."
        cook.page.leaveRow()
        assertNull(cook.saved)
        assertEquals("Mix.", cook.page.draft.steps.first().text)
    }

    @Test
    fun `an ingredient that was emptied leaves the list, and a tap on a row under it opens the right one`() {
        val cook = Cook(BREAD)
        cook.page.openRow(RowList.Amounts, 0)
        cook.open<OpenAmount>().run {
            amount = ""
            item = ""
        }
        cook.page.openRow(RowList.Amounts, 2)
        assertEquals("water", cook.open<OpenAmount>().item)
        assertEquals(listOf("salt", "water"), cook.recipe.amounts.map { it.item })
    }

    @Test
    fun `a group heading is a row of its own`() {
        val cook = Cook(BREAD)
        cook.page.addRow(RowList.Amounts, isHeading = true)
        cook.open<OpenHeading>().name = " For the crust "
        cook.page.finishRow()
        assertEquals(AmountRow(heading = "For the crust"), cook.recipe.amounts.last())
        cook.page.openRow(RowList.Amounts, 3)
        assertEquals("For the crust", cook.open<OpenHeading>().name)
    }

    @Test
    fun `a step keeps its timer, and one without words can't be kept`() {
        val cook = Cook(BREAD)
        cook.page.openRow(RowList.Steps, 0)
        cook.open<OpenStep>().run {
            timer = "5"
            text = " "
        }
        cook.page.finishRow()
        assertTrue(cook.page.open!!.showsProblem)
        cook.open<OpenStep>().text = "Mix well."
        cook.page.finishRow()
        assertEquals(StepRow("Mix well.", timerMinutes = 5), cook.recipe.steps.first())
    }

    @Test
    fun `a new row that stays empty is never added`() {
        val cook = Cook(BREAD)
        cook.page.addRow(RowList.Lines)
        cook.page.addAnother()
        assertEquals(0, cook.open<OpenLine>().index)
        cook.page.finishRow()
        assertNull(cook.page.open)
        assertNull(cook.saved)
    }

    @Test
    fun `moving and removing rows keeps the open one open`() {
        val cook = Cook(BREAD)
        cook.page.openRow(RowList.Steps, 2)
        cook.page.moveRow(RowList.Steps, 1, 1)
        assertEquals(listOf("Mix.", "Bake.", "Knead."), cook.recipe.steps.map { it.text })
        assertEquals(1, cook.page.open!!.index)
        cook.page.removeRow(RowList.Steps, 0)
        assertEquals(0, cook.page.open!!.index)
        cook.page.moveRow(RowList.Steps, 0, -1)
        assertEquals(listOf("Bake.", "Knead."), cook.recipe.steps.map { it.text })
        cook.page.removeRow(RowList.Steps, 0)
        assertNull(cook.page.open)
    }

    @Test
    fun `no more tips are offered than the account takes`() {
        val cook = Cook(BREAD.copy(lines = List(LayoutLimits.TIPS) { "Tip $it" }))
        assertFalse(cook.page.hasRoomIn(RowList.Lines))
        cook.page.addRow(RowList.Lines)
        assertNull(cook.page.open)
    }

    @Test
    fun `a chapter with a text starts with its paragraphs as steps`() {
        val cook = Cook(body = "**Mix** the flour.\n\n- salt\n- water\n\nBake it.")
        assertTrue(cook.page.isFromText)
        assertNull(cook.saved)
        cook.page.saveStart()
        assertEquals(listOf("Mix the flour.", "salt", "water", "Bake it."), cook.recipe.steps.map { it.text })
    }

    @Test
    fun `Publish says what is missing, and is ready once it is there`() {
        val cook = Cook(RecipeDraft(servesAmount = 2.0, steps = listOf(StepRow("Mix."))))
        assertFalse(cook.page.isReady())
        assertEquals(1, cook.page.refusals)
        assertEquals(listOf(MissingPart.Time, MissingPart.Ingredients), cook.page.draft.missing)
        cook.page.typeNumber(NumberField.Prep, "5")
        cook.page.addRow(RowList.Amounts)
        cook.open<OpenAmount>().item = "flour"
        // Publish keeps the open row first, as Done would.
        assertTrue(cook.page.isReady())
        assertEquals("flour", cook.recipe.amounts.single().item)
    }

    @Test
    fun `a how-to keeps hours and minutes as one time`() {
        val cook = Cook(HowToDraft(totalMinutes = 150))
        assertEquals("2" to "30", cook.page.numberIn(NumberField.Hours) to cook.page.numberIn(NumberField.Minutes))
        cook.page.typeNumber(NumberField.Hours, "1")
        assertEquals(90, cook.howTo.totalMinutes)
        cook.page.typeNumber(NumberField.Hours, "")
        cook.page.typeNumber(NumberField.Minutes, "")
        assertNull(cook.howTo.totalMinutes)
    }

    @Test
    fun `risky work needs safety notes before it can be published`() {
        val shelf = HowToDraft(
            difficulty = HowToFields.Difficulty.EASY,
            totalMinutes = 60,
            amounts = listOf(AmountRow(item = "a board")),
            steps = listOf(StepRow("Saw it.", check = "The cut is straight.")),
        )
        val cook = Cook(shelf)
        assertTrue(cook.page.isReady())
        cook.page.change(shelf.copy(isRisky = true))
        assertFalse(cook.page.isReady())
        assertEquals(listOf(MissingPart.SafetyNotes), cook.page.draft.missing)
        assertEquals("The cut is straight.", cook.howTo.steps.single().check)
    }
}
