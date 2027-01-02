/*
 * Checks the small rules of Story stats and its file (S1-E16-38; the same cases as the website's
 * statsCsv.test.ts and hoursGrid.test.ts).
 * Who calls it: ./gradlew :androidApp:testDebugUnitTest.
 * What it calls next: StatsRules.kt and StatsCsv.kt in :shared:ui.
 */
package tech.ghemotoc.android.storystats

import org.junit.Test
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.ui.storystats.StatsCsvWords
import tech.ghemotoc.ui.storystats.busiestHour
import tech.ghemotoc.ui.storystats.chaptersFoldedAway
import tech.ghemotoc.ui.storystats.followerHeights
import tech.ghemotoc.ui.storystats.rateText
import tech.ghemotoc.ui.storystats.statsCsvText
import tech.ghemotoc.ui.storystats.statsFileName
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

private val words = StatsCsvWords(
    headings = listOf("Section", "Item", "Value"),
    fewerThanFive = "fewer than 5",
    sections = StatsCsvWords.Sections("Totals", "Chapters", "Countries", "Language editions", "Where reads come from", "Saves and shares"),
    totals = StatsCsvWords.Totals("Reads", "Readers who finished", "Likes", "Comments", "New followers", "Shares"),
    saves = StatsCsvWords.Saves("Added to bookshelves", "Saved for later", "Added to library", "Shares", "Quote cards"),
    chapterName = { "Chapter $it" },
    countryName = { if (it == "other") "Other countries" else it },
    languageName = { it },
    sourceName = { it },
)

/** Numbers with one chapter of a story called [title]. */
private fun numbers(title: String): StoryStats {
    val total = """{"now":10,"before":null,"change":null}"""
    return DataJson.decodeFromString(
        StoryStats.serializer(),
        """{"outcome":"ok","deep":true,"totals":{"reads":$total,"finished":{"now":null},"likes":$total,"comments":$total,
            "followers":$total,"shares":$total,"finishedPercent":null},
            "chapters":[{"storyTitle":"$title","position":1,"title":"","reads":1034,"likes":null,"comments":7}],
            "countries":[{"country":"RO","reads":812},{"country":"other","reads":null}]}""",
    )
}

private fun hour(weekday: Int, hour: Int, reads: Int?) = StoryStats.HoursItem(weekday, hour, reads)

class StatsRulesTest {
    @Test
    fun `the file has one line for each total and words for a small number`() {
        val lines = statsCsvText(numbers("The Lamp"), words).removePrefix("\uFEFF").split("\r\n")
        assertEquals("Section,Item,Value", lines.first())
        assertEquals("Totals,Reads,10", lines[1])
        assertEquals("Totals,Readers who finished,fewer than 5", lines[2])
        assertEquals("Chapters,The Lamp · Chapter 1 · Reads,1034", lines[7])
        assertEquals("Countries,Other countries,fewer than 5", lines.last())
    }

    @Test
    fun `the file starts with the mark that keeps ș and ț right in a spreadsheet`() {
        assertTrue(statsCsvText(numbers("Ploaia"), words).startsWith("\uFEFF"))
    }

    @Test
    fun `a title with a comma or a quote stays in one cell`() {
        val text = statsCsvText(numbers("Salt, \\\"light\\\""), words)
        assertTrue("Chapters,\"Salt, \"\"light\"\" · Chapter 1 · Reads\",1034" in text)
    }

    @Test
    fun `the name of the file has no letters a phone refuses`() {
        assertEquals("What now  stats 2026-11-29 to 2026-12-28.csv", statsFileName("What now? stats 2026-11-29 to 2026-12-28.csv"))
    }

    @Test
    fun `the busiest hour is the one with the most reads, the first of two alike`() {
        val best = busiestHour(listOf(hour(1, 9, null), hour(5, 20, 31), hour(6, 20, 40), hour(7, 8, 40)))
        assertEquals(hour(6, 20, 40), best)
        assertNull(busiestHour(listOf(hour(1, 9, null))))
        assertNull(busiestHour(emptyList()))
    }

    @Test
    fun `a long book opens on its last five chapters`() {
        assertEquals(0, chaptersFoldedAway(5))
        assertEquals(10, chaptersFoldedAway(15))
    }

    @Test
    fun `a rate has one decimal, and none when it is whole`() {
        assertEquals("9.4", rateText(9.4))
        assertEquals("9", rateText(9.0))
        assertEquals("0.5", rateText(0.5))
    }

    @Test
    fun `the line of followers ends three round steps up, as on the website`() {
        // 244 needs steps of 100, so the top is 300.
        assertEquals(listOf(0.0, 0.5, 244 / 300.0), followerHeights(listOf(0, 150, 244)))
        // A few followers never fill the chart: the top is at least 6.
        assertEquals(listOf(1.0), followerHeights(listOf(6)))
    }

    @Test
    fun `fewer than five followers stand at one height, whatever their number`() {
        assertEquals(listOf(2.5 / 6, 5.0 / 6), followerHeights(listOf(null, 5)))
        assertEquals(emptyList(), followerHeights(emptyList()))
    }
}
