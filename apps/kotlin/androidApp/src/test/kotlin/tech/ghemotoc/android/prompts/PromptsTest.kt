/* The writing prompts: their order on the page, their names, and their days (S1-E16-31). */
package tech.ghemotoc.android.prompts

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.time.Instant
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.android.home.storyJson
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.dayNamed
import tech.ghemotoc.data.daysUntil
import tech.ghemotoc.ui.prompts.PromptAnswer
import tech.ghemotoc.ui.prompts.PromptsRepository
import tech.ghemotoc.ui.prompts.firstItem
import tech.ghemotoc.ui.prompts.WritingKind
import tech.ghemotoc.ui.prompts.promptOfTheWeek
import tech.ghemotoc.ui.prompts.promptNumberOf
import tech.ghemotoc.ui.prompts.promptTag
import tech.ghemotoc.ui.prompts.topicsOf

class PromptsTest {
    private fun prompt(id: String, kind: String = "weekly", isCurrent: Boolean = false) =
        PromptAnswer(id, kind, "Words", startsOn = "2026-12-21", endsOn = "2026-12-27", isCurrent = isCurrent)

    @Test
    fun `a prompt comes with its stories, and new fields of the database are skipped`() = runBlocking {
        val database = FakeHomeDatabase(
            mutableMapOf(
                "prompts_page" to """[{"prompt_id":"a","prompt_kind":"weekly","words":"Write.","words_language":"sv",
                    "tag_name":null,"starts_on":"2026-12-21","ends_on":"2026-12-27","is_current":true,"campaign_slug":null,
                    "total":1,"stories":[${storyJson("salt")}],"new":1}]""",
            ),
        )
        val prompts = assertIs<DataResult.Success<List<PromptAnswer>>>(PromptsRepository(database).started("sv")).value
        assertEquals(listOf("salt"), prompts.single().stories.map { it.slug })
        assertEquals("sv", prompts.single().wordsLanguage)
    }

    @Test
    fun `the prompt of the week is a weekly one that still runs, never a campaign`() {
        val week = prompt("week", isCurrent = true)
        assertEquals(week, promptOfTheWeek(listOf(prompt("oz", "campaign", isCurrent = true), week, prompt("old"))))
        assertNull(promptOfTheWeek(listOf(prompt("oz", "campaign", isCurrent = true), prompt("old"))))
    }

    @Test
    fun `the page opens on the prompt a tag names, and at its start for one that isn't there`() {
        val prompts = listOf(prompt("a"), prompt("b"))
        assertEquals(2, firstItem(prompts, "b"))
        assertEquals(0, firstItem(prompts, "gone"))
        assertEquals(0, firstItem(prompts, null))
    }

    @Test
    fun `a tag is in the reader's language, else in English, else missing`() {
        val names = mapOf("en" to "New Year promise", "ro" to "Promisiune de Anul Nou")
        assertEquals("Promisiune de Anul Nou", promptTag(names, "ro"))
        assertEquals("New Year promise", promptTag(names, "de"))
        assertNull(promptTag(emptyMap(), "de"))
    }

    @Test
    fun `the days left are counted by the calendar of Romania`() {
        val lastDay = CalendarDay(2026, 12, 27)
        // 21:59 UTC is still the 24th in Bucharest, and a minute later it is the 25th there.
        assertEquals(3, daysUntil(lastDay, Instant.parse("2026-12-24T21:59:00Z")))
        assertEquals(2, daysUntil(lastDay, Instant.parse("2026-12-24T22:00:00Z")))
        assertEquals(0, daysUntil(lastDay, Instant.parse("2026-12-27T12:00:00Z")))
        assertEquals(0, daysUntil(lastDay, Instant.parse("2027-01-05T12:00:00Z")))
    }

    @Test
    fun `a day is read from its text, and any other text is none`() {
        assertEquals(CalendarDay(2027, 1, 18), dayNamed("2027-01-18"))
        assertNull(dayNamed("soon"))
    }

    @Test
    fun `a library prompt opens from the number at the end of its address`() {
        assertEquals(2073, promptNumberOf("the-robots-bedtime-question-2073"))
        assertEquals(12, promptNumberOf("12"))
        for (address in listOf("fantasy", "story-", "0", "story-007x")) assertNull(promptNumberOf(address), address)
    }

    @Test
    fun `topics without a prompt are left out, in the order of the website`() {
        val counts = mapOf("poem" to mapOf("nature" to 3, "love" to 1, "sad" to 0))
        assertEquals(listOf("love", "nature"), counts.topicsOf(WritingKind.Poem))
        assertEquals(emptyList(), counts.topicsOf(WritingKind.Play))
    }
}
