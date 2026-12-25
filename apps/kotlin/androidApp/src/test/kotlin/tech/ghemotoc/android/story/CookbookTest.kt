/*
 * Tests of a cookbook's page: what its chapters are called and which the filters keep (S1-E16-26;
 * the same cases as the website's cookbookContents.test.ts).
 * Who calls it: Gradle's testDebugUnitTest.
 */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.core.api.LayoutSummaryAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.ui.story.CookbookFilters
import tech.ghemotoc.ui.story.CookbookKind
import tech.ghemotoc.ui.story.cookbook
import tech.ghemotoc.ui.story.cookbookRows
import tech.ghemotoc.ui.story.firstRecipe
import tech.ghemotoc.ui.story.laidOutCount

class CookbookTest {
    /** An introduction, a slow vegetarian recipe, a quick vegan one, a quick one and one that says nothing. */
    private val book = storyPage()
        .withChapter(2) { it.recipe(80, "vegetarian") }
        .withChapter(3) { it.recipe(25, "vegan", "gluten_free") }
        .withChapter(4) { it.recipe(29) }
        .withChapter(5) { it.recipe(null) }

    private fun StoryPageChapterAnswer.recipe(minutes: Int?, vararg diet: String) =
        copy(layout = "recipe", layoutSummary = LayoutSummaryAnswer(minutes, diet.toList()))

    private fun StoryPageAnswer.shown(filters: CookbookFilters) = cookbookRows(chapters, filters, isOpen = false).map { it.number }

    @Test
    fun aStoryWithOneRecipeIsACookbook() {
        assertEquals(CookbookKind.RECIPES, book.cookbook)
        assertNull(storyPage().cookbook)
    }

    @Test
    fun aBookOfGuidesOnlyHasSteps() {
        val guides = storyPage().withChapter(2) { it.copy(layout = "how_to") }
        assertEquals(CookbookKind.STEPS, guides.cookbook)
        assertNull(guides.firstRecipe)
    }

    @Test
    fun theCountAndTheButtonLeaveOutTheIntroduction() {
        assertEquals(4, book.laidOutCount(CookbookKind.RECIPES))
        assertEquals("c-2", book.firstRecipe)
    }

    @Test
    fun aDraftIsNeitherCountedNorStarted() {
        val withDraft = book.withChapter(2) { it.copy(status = StoryPageChapterAnswer.Status.DRAFT) }
        assertEquals(3, withDraft.laidOutCount(CookbookKind.RECIPES))
        assertEquals("c-3", withDraft.firstRecipe)
    }

    @Test
    fun vegetarianKeepsVeganRecipesToo() = assertEquals(listOf(2, 3), book.shown(CookbookFilters(isVegetarian = true)))

    @Test
    fun under30MinutesNeedsAKnownTimeBelow30() = assertEquals(listOf(3, 4), book.shown(CookbookFilters(isQuick = true)))

    @Test
    fun bothFiltersTogetherKeepWhatPassesBoth() =
        assertEquals(listOf(3), book.shown(CookbookFilters(isVegetarian = true, isQuick = true)))

    @Test
    fun aLongBookShowsTenUntilItIsOpenedOrFiltered() {
        val many = List(24) { index -> book.chapters[2].copy(code = "m-$index", number = index + 1) }
        assertEquals(10, cookbookRows(many, CookbookFilters(), isOpen = false).size)
        assertEquals(24, cookbookRows(many, CookbookFilters(), isOpen = true).size)
        assertEquals(24, cookbookRows(many, CookbookFilters(isQuick = true), isOpen = false).size)
    }

    @Test
    fun aDietThisVersionDoesNotKnowChangesNothing() {
        val odd = book.withChapter(4) { it.recipe(10, "carnivore") }
        assertEquals(listOf(2, 3), odd.shown(CookbookFilters(isVegetarian = true)))
    }
}
