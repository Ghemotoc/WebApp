/*
 * The rows of a recipe and a how-to guide (S1-E16-26).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue
import tech.ghemotoc.core.api.HowToFields
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.RecipeAmount
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.TickList
import tech.ghemotoc.ui.reader.guideRows
import tech.ghemotoc.ui.reader.recipeRows

class LayoutRowsTest {
    private val dumplings = RecipeFields(
        serves = RecipeFields.Serves(amount = 4.0),
        ingredients = listOf(
            RecipeFields.IngredientsItem(heading = "Dough"),
            RecipeFields.IngredientsItem(quantity = 500.0, unit = "g", item = "potatoes", note = "boiled"),
        ),
        steps = listOf(RecipeFields.StepsItem("Knead.", timerMinutes = 5)),
        storyBehind = "Every August.\n\nTwice.",
    )
    private val legs = HowToFields(
        tools = listOf("hand saw"),
        safetyNotes = "Clamp the batten.",
        steps = listOf(HowToFields.StepsItem("Saw.", check = "it is square.")),
    )

    @Test
    fun `an ingredient has its amount, its name and the writer's note`() {
        val row = recipeRows(dumplings).filterIsInstance<LayoutRow.Tick>().single()
        assertEquals(LayoutRow.Tick(TickList.INGREDIENTS, 1, RecipeAmount(500.0, "g"), "potatoes, boiled"), row)
    }

    @Test
    fun `a recipe without a number of servings has nothing to change them with`() {
        assertTrue(LayoutRow.Servings in recipeRows(dumplings))
        assertFalse(LayoutRow.Servings in recipeRows(dumplings.copy(serves = null)))
    }

    @Test
    fun `only the steps of a recipe open Cook view`() {
        val opening = recipeRows(dumplings).filterIsInstance<LayoutRow.PartName>().filter { it.opensCookView }
        assertEquals(1, opening.size)
        assertTrue(guideRows(legs).filterIsInstance<LayoutRow.PartName>().none { it.opensCookView })
    }

    @Test
    fun `every recipe ends with what is in it and the reminder to check`() {
        assertIs<LayoutRow.Contains>(recipeRows(dumplings).last())
    }

    @Test
    fun `an empty line in the story behind isn't a paragraph`() {
        assertEquals(listOf("Every August.", "Twice."), recipeRows(dumplings).filterIsInstance<LayoutRow.Words>().map { it.words })
    }

    @Test
    fun `safety notes stand before the first step`() {
        val rows = guideRows(legs)
        assertTrue(rows.indexOfFirst { it is LayoutRow.SafetyNotes } < rows.indexOfFirst { it is LayoutRow.GuideStep })
    }

    @Test
    fun `a tool starts with a capital`() {
        assertEquals("Hand saw", guideRows(legs).filterIsInstance<LayoutRow.Tick>().single().words)
    }
}
