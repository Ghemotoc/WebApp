/*
 * Tests how the choices on "What readers see" are read and what each change sends (S1-E16-104).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonPrimitive

private const val CHOICES = """{"outcome":"ok","areas":["characters"],
  "items":{"a":{"is_private":true,"show_from":null},"b":{"is_private":false,"show_from":"ch4"},"c":{"is_private":false,"show_from":"gone"}},
  "sheet_parts":{"b":["basics","d1"]},"chapters":[{"code":"ch1","position":1,"title":""},{"code":"ch4","position":4,"title":"Forty lamps"}]}"""

class ReaderViewRepositoryTest {
    private fun <T> valueOf(answer: DataResult<T>): T = (answer as DataResult.Success).value

    @Test
    fun eachItemKnowsTheChapterItWaitsFor() = runTest {
        val choices = valueOf(ReaderViewRepository(FakeDatabaseCalls(CHOICES)).visibility("stairwell"))
        assertEquals(true, choices.of("a").isPrivate)
        assertEquals("Forty lamps", choices.chapterOf("b")?.title)
        assertEquals(null, choices.chapterOf("c"), "A chapter that is gone counts as the start.")
        assertEquals(null, choices.chapterOf("never touched"))
        assertEquals(listOf("basics", "d1"), choices.partsOf("b"))
        assertEquals(emptyList(), choices.partsOf("a"))
    }

    @Test
    fun aPartIsAddedOnceAndTakenAway() {
        assertEquals(listOf("basics", "inside"), listOf("basics").with("inside", isOn = true))
        assertEquals(listOf("basics"), listOf("basics").with("basics", isOn = true))
        assertEquals(emptyList(), listOf("basics").with("basics", isOn = false))
    }

    @Test
    fun eachChangeSendsWhatTheDatabaseAsksFor() = runTest {
        val calls = FakeDatabaseCalls("""{"outcome":"ok"}""")
        val readerView = ReaderViewRepository(calls)
        readerView.setAreas("stairwell", emptyList())
        readerView.setShowFrom("b", "", "stairwell")
        readerView.setSheetParts("b", listOf("notes"))
        // An empty list and an empty chapter have a meaning, so they are sent and not left out.
        assertEquals(JsonArray(emptyList()), calls.sentArgs[0]!!["areas"])
        assertEquals(JsonPrimitive(""), calls.sentArgs[1]!!["chapter_code"])
        assertEquals(JsonPrimitive("stairwell"), calls.sentArgs[1]!!["in_story_slug"])
        assertEquals(JsonArray(listOf(JsonPrimitive("notes"))), calls.sentArgs[2]!!["parts"])
    }

    @Test
    fun onlyThePreviewNamesAWaitingChapter() = runTest {
        val answer = """{"outcome":"ok","is_published":false,"story":{"id":"s1","slug":"x","title":"X"},"areas":["characters"],
          "characters":[{"id":"c1","name":"Ana","show_from":{"code":"ch4","position":4,"title":"Forty lamps"}},{"id":"c2","name":"Ion","show_from":null}]}"""
        val preview = valueOf(ReaderViewRepository(FakeDatabaseCalls(answer)).preview("x"))
        assertEquals(false, preview.isPublished)
        assertEquals(listOf<ShowsFrom?>(ShowsFrom(4, "Forty lamps"), null), preview.characters.map { it.showsFrom })
    }
}
