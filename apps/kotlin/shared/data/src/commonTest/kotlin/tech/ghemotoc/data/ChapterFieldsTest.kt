/*
 * Tests writing a recipe and a how-to (S1-E16-44): the text and the fields are saved one after the
 * other, no field is lost on the way, and a chapter keeps its words when its layout changes.
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonElement
import tech.ghemotoc.core.api.RecipeFields
import tech.ghemotoc.core.rules.AmountRow
import tech.ghemotoc.core.rules.HowToDraft
import tech.ghemotoc.core.rules.RecipeDraft
import tech.ghemotoc.core.rules.StepRow

/** Longer than the pause before a save, and than the pause before a new try, in milliseconds. */
private const val AFTER_THE_PAUSE = 600L
private const val AFTER_THE_RETRY = 10_100L

@OptIn(ExperimentalCoroutinesApi::class)
class ChapterFieldsTest {
    private val account = FakeWritingAccount().apply { layout = "recipe" }
    private val kept = KeptDrafts(MemoryDeviceStore())
    private lateinit var desk: WritingDesk

    private fun json(text: String): JsonElement = DataJson.parseToJsonElement(text)

    private fun TestScope.openChapter(): ChapterSaver {
        val chapter = FakePublishing(account)
        desk = WritingDesk(
            WritingRepository(account, account),
            kept,
            FakeWriterSession(),
            PublishingRepository(chapter, chapter),
            ChapterHistoryRepository(account, account),
            account,
            backgroundScope,
        )
        return desk.open("ch4").also { runCurrent() }
    }

    private fun TestScope.wait(millis: Long) {
        advanceTimeBy(millis)
        runCurrent()
    }

    private val ChapterSaver.page get() = assertIs<ChapterSheet.Open>(sheet.value)

    private val ChapterSaver.recipe get() = assertIs<RecipeDraft>(draftOf(page.place.layout, page.words.fields))

    /** What the page does at every change: the fields, and the text that writes them out. */
    private fun ChapterSaver.write(draft: RecipeDraft, body: String) = type { it.copy(body = body, fields = fieldsOf(draft)) }

    @Test
    fun aRecipeOpensWithItsFieldsAndSavesNothingByItself() = runTest {
        account.fields = json("""{"serves":{"amount":4.0},"ingredients":[],"steps":[{"text":"Boil."}],"diet":["vegan"]}""")
        val saver = openChapter()
        wait(AFTER_THE_RETRY)
        assertEquals(4.0, saver.recipe.servesAmount)
        assertEquals("Boil.", saver.recipe.steps.single().text)
        assertEquals(listOf(RecipeFields.DietItem.VEGAN), saver.recipe.diet)
        assertTrue(account.sent.isEmpty() && account.sentFields.isEmpty())
    }

    @Test
    fun theTextGoesFirstAndThenTheFieldsWithWholeNumbers() = runTest {
        val saver = openChapter()
        saver.write(RecipeDraft(servesAmount = 4.0, amounts = listOf(AmountRow(quantity = 0.5, item = "salt"))), "Serves 4")
        wait(AFTER_THE_PAUSE)
        assertEquals(listOf("Serves 4"), account.sent)
        assertEquals("""{"serves":{"amount":4},"ingredients":[{"quantity":0.5,"item":"salt"}]}""", account.fields.toString())
        assertEquals(SaveState.Saved, saver.page.save)
        assertEquals(5, account.version)
        assertNull(kept.read("lia", "ch4"))
    }

    @Test
    fun aChangeThatLeavesTheTextAsItIsSendsOnlyTheFields() = runTest {
        val saver = openChapter()
        saver.write(RecipeDraft(servesUnit = "people"), account.body)
        wait(AFTER_THE_PAUSE)
        assertTrue(account.sent.isEmpty())
        assertEquals(1, account.sentFields.size)
        assertEquals(SaveState.Saved, saver.page.save)
    }

    @Test
    fun fieldsThatDidNotGetThroughGoWithTheNextTry() = runTest {
        val saver = openChapter()
        account.fieldsProblem = DataProblem.Offline
        saver.write(RecipeDraft(steps = listOf(StepRow("Boil."))), "1. Boil.")
        wait(AFTER_THE_PAUSE)
        assertEquals(SaveState.OnDevice, saver.page.save)
        // The copy on this phone knows the version its text made, so it is no other device's.
        assertEquals(account.version, kept.read("lia", "ch4")?.baseVersion)
        account.fieldsProblem = null
        wait(AFTER_THE_RETRY)
        assertEquals(listOf("1. Boil."), account.sent)
        assertEquals("""{"steps":[{"text":"Boil."}]}""", account.fields.toString())
        assertEquals(SaveState.Saved, saver.page.save)
    }

    @Test
    fun aTextWhoseAnswerWasLostIsNoOtherDevicesText() = runTest {
        val saver = openChapter()
        account.losesTheNextAnswer = true
        saver.write(RecipeDraft(steps = listOf(StepRow("Boil."))), "1. Boil.")
        wait(AFTER_THE_PAUSE)
        wait(AFTER_THE_RETRY)
        wait(AFTER_THE_PAUSE)
        assertEquals(SaveState.Saved, saver.page.save)
        assertEquals("""{"steps":[{"text":"Boil."}]}""", account.fields.toString())
        assertEquals(1, account.sentFields.size)
    }

    @Test
    fun aRecipeSavedOnAnotherDeviceMeanwhileIsAChoice() = runTest {
        val saver = openChapter()
        account.version = 9
        account.fields = json("""{"serves":{"amount":6}}""")
        saver.write(RecipeDraft(servesAmount = 4.0), "Serves 4")
        wait(AFTER_THE_PAUSE)
        assertIs<SaveState.Conflict>(saver.page.save)
        saver.keepOtherText()
        wait(AFTER_THE_PAUSE)
        assertEquals(6.0, saver.recipe.servesAmount)
        assertTrue(account.sentFields.isEmpty())
    }

    @Test
    fun aFieldThisAppDoesNotKnowOpensTheChapterOnTheWebsite() = runTest {
        account.fields = json("""{"serves":{"amount":4},"oven_degrees":200}""")
        val saver = openChapter()
        assertTrue(saver.page.place.needsWebsite)
        account.fields = json("""{"diet":["a_new_diet"]}""")
        assertTrue(assertIs<DataResult.Success<SavedChapter>>(WritingRepository(account, account).chapter("ch4")).value.place.needsWebsite)
    }

    @Test
    fun whatASwitchLeftBehindIsNotThisLayoutsFields() = runTest {
        account.fields = json("""{"difficulty":"easy","tools":["saw"]}""")
        val saver = openChapter()
        assertFalse(saver.page.place.needsWebsite)
        assertTrue(saver.recipe.isEmpty)
    }

    @Test
    fun aRecipeThatBecomesProseKeepsItsTextAndItsFieldsWaitInTheAccount() = runTest {
        account.fields = json("""{"serves":{"amount":4}}""")
        account.body = "Serves 4"
        val saver = openChapter()
        assertTrue(desk.shaper(saver).setLayout("prose"))
        assertEquals("Serves 4", saver.page.words.body)
        assertNull(saver.page.words.fields)
        assertEquals(1, saver.page.edition)
        assertTrue(desk.shaper(saver).setLayout("recipe"))
        assertEquals(4.0, saver.recipe.servesAmount)
        wait(AFTER_THE_RETRY)
        assertTrue(account.sent.isEmpty() && account.sentFields.isEmpty())
    }

    @Test
    fun aRecipeThatBecomesAHowToStartsWithNoFieldsOfItsOwn() = runTest {
        account.fields = json("""{"serves":{"amount":4}}""")
        val saver = openChapter()
        assertTrue(desk.shaper(saver).setLayout("how_to"))
        assertEquals(HowToDraft(), draftOf("how_to", saver.page.words.fields))
        saver.type { it.copy(body = "Tools", fields = fieldsOf(HowToDraft(lines = listOf("saw")))) }
        wait(AFTER_THE_PAUSE)
        assertEquals("""{"tools":["saw"]}""", account.fields.toString())
    }

    @Test
    fun anEarlierVersionBringsItsFieldsBack() = runTest {
        val saver = openChapter()
        account.earlierFields = json("""{"serves":{"amount":2}}""")
        assertIs<RestoreAnswer.Restored>(saver.restore(ChapterVersion("v1", "2026-12-01T18:00:00Z"), "Soup"))
        assertEquals(2.0, saver.recipe.servesAmount)
        wait(AFTER_THE_RETRY)
        assertTrue(account.sentFields.isEmpty())
    }

    @Test
    fun aRecipeGoesOutOnlyWhenEveryRequiredPartIsFilledIn() = runTest {
        val saver = openChapter()
        val publisher = desk.publisher(saver).also { it.load() }
        val soup = RecipeDraft(servesAmount = 4.0, cookMinutes = 20, amounts = listOf(AmountRow(item = "leeks")))
        saver.write(soup, "Serves 4")
        assertFalse(publisher.run(PublishStep.Publish()))
        assertEquals(PublishProblem.NotFilledIn, assertIs<PublishingPage.Open>(publisher.page.value).problem)
        saver.write(soup.copy(steps = listOf(StepRow("Boil."))), "Serves 4, boil")
        assertTrue(publisher.run(PublishStep.Publish()))
    }

    @Test
    fun recipesAreOfferedForNonfictionWhileTheyAreSwitchedOn() = runTest {
        val writing = WritingRepository(account, account)
        assertTrue(writing.offersRecipes("nonfiction_essays"))
        assertFalse(writing.offersRecipes("fiction"))
        account.hasRecipes = false
        assertFalse(writing.offersRecipes("nonfiction_essays"))
    }
}
