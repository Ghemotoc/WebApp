/* The writing guides: their order, what comes next, and a guide's words (S1-E16-27). */
package tech.ghemotoc.android.guides

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.guides.Guide
import tech.ghemotoc.ui.guides.GuideArea
import tech.ghemotoc.ui.guides.GuideAreaContent
import tech.ghemotoc.ui.guides.GuideContent
import tech.ghemotoc.ui.guides.GuideExercise
import tech.ghemotoc.ui.guides.GuideStep
import tech.ghemotoc.ui.guides.GuidesRepository
import tech.ghemotoc.ui.guides.guideAreas
import tech.ghemotoc.ui.guides.guideText
import tech.ghemotoc.ui.guides.nextGuides
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun

class GuidesTest {
    private val start = GuideAreaContent("Start", order = 1)
    private val people = GuideAreaContent("Characters", order = 2)

    private fun content(area: String, order: Int = 1, related: List<String> = emptyList()) = GuideContent(
        "Title", area, order, minutes = 3, "Intro", listOf(GuideStep("First", "Words")), tryIt = GuideExercise("Write."), related = related,
    )

    private fun guide(key: String, area: String, order: Int = 1, related: List<String> = emptyList()) =
        Guide(key, "en", content(area, order, related))

    private fun keysOf(areas: List<GuideArea>) = areas.map { area -> area.key to area.guides.map { it.key } }

    @Test
    fun `areas and guides stand in the order the team gave them`() {
        val areas = guideAreas(
            mapOf("people" to people, "start" to start, "home" to GuideAreaContent("Writing guides", 0), "empty" to start),
            listOf(guide("b", "start", 2), guide("villain", "people"), guide("a", "start", 1), guide("lost", "taken-down")),
        )
        assertEquals(listOf("start" to listOf("a", "b"), "people" to listOf("villain")), keysOf(areas))
    }

    @Test
    fun `the team's own picks come next`() {
        val first = guide("a", "start", 1, related = listOf("villain", "gone"))
        val guides = listOf(first, guide("b", "start", 2), guide("villain", "people"))
        val areas = guideAreas(mapOf("start" to start, "people" to people), guides)
        assertEquals(listOf("villain"), nextGuides(first, areas).map { it.key })
    }

    @Test
    fun `without picks the rest of the area comes next, going round to its first guide`() {
        val last = guide("c", "start", 3)
        val areas = guideAreas(mapOf("start" to start), listOf(guide("a", "start", 1), guide("b", "start", 2), last))
        assertEquals(listOf("a", "b"), nextGuides(last, areas).map { it.key })
        assertEquals(emptyList(), nextGuides(last, guideAreas(mapOf("start" to start), listOf(last))))
    }

    @Test
    fun `a guide this app can't read is left out and the others stay`() = runBlocking {
        val good = """{"title":"One","area":"start","order":1,"minutes":2,
            "intro":"","steps":[],"tryIt":{"title":"T","text":"Write."},"new":1}"""
        val answers = mutableMapOf(
            "published_guides" to """[{"entry_key":"one","language_code":"en","content":$good},
                {"entry_key":"two","language_code":"en","content":{"title":"Two"}}]""",
            "website_content" to """[{"entry_key":"start","language_code":"en","content":{"title":"Start","order":1}}]""",
        )
        val database = FakeHomeDatabase(answers)
        val areas = assertIs<DataResult.Success<List<GuideArea>>>(GuidesRepository(database).areas("ro")).value
        assertEquals(listOf("start" to listOf("one")), keysOf(areas))
        database.problems["website_content"] = DataProblem.Offline
        assertEquals(DataProblem.Offline, assertIs<DataResult.Failure>(GuidesRepository(database).areas("ro")).problem)
    }

    @Test
    fun `the text is the intro, then each step, with the example under the first`() {
        val text = guideText(content("start").copy(intro = "One.\n\nTwo.", steps = listOf(GuideStep("A", "B"), GuideStep("C", "D"))), slip = "Slip")
        assertEquals(6, text.parts.size)
        assertIs<ChapterPart.Heading>(text.parts[2])
        assertEquals(3, text.exampleAfter)
    }

    @Test
    fun `the app's name is filled in and the website's own links get their site`() {
        val text = guideText(content("start").copy(intro = "On {{productName}}, [read it](/s/salt)."), slip = "Slip")
        val runs = assertIs<ChapterPart.Paragraph>(text.parts.first()).runs.filterIsInstance<TextRun.Words>()
        assertEquals("On ${GhemotocBrand.productName}, read it.", runs.joinToString("") { it.text })
        assertEquals("${GhemotocBrand.siteUrl}/s/salt", runs.first { it.link != null }.link)
    }
}
