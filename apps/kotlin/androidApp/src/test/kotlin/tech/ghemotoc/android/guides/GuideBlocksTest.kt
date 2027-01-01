/* The words of the blocks inside a guide's steps, and the parts of its exercise (S1-E16-45). */
package tech.ghemotoc.android.guides

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.serialization.json.Json
import tech.ghemotoc.ui.guides.GuideContent
import tech.ghemotoc.ui.guides.guideText
import tech.ghemotoc.ui.guides.readableBlocks
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.plainText

private const val PLAIN_EXERCISE = """{"title":"T","text":"Write."}"""

class GuideBlocksTest {
    private val lenient = Json { ignoreUnknownKeys = true }

    /** A guide with one step whose text is [body] and whose blocks are [blocks]. */
    private fun guide(blocks: String, body: String = "One.\n\nTwo.", tryIt: String = PLAIN_EXERCISE, example: String = "null"): GuideContent {
        val step = """{"heading":"Step","body":${Json.encodeToString(body)},"blocks":$blocks}"""
        return lenient.decodeFromString(
            """{"title":"G","area":"start","order":1,"minutes":2,"intro":"","steps":[$step],"example":$example,"tryIt":$tryIt}""",
        )
    }

    /** The step's words, a line for each part, without its heading. */
    private fun wordsOf(guide: GuideContent) = guideText(guide, slip = "Slip").parts.drop(1).map(::wordsOf)

    private fun wordsOf(part: ChapterPart): String = when (part) {
        is ChapterPart.Paragraph -> part.runs.plainText
        is ChapterPart.Quote -> "> " + part.parts.joinToString(" / ", transform = ::wordsOf)
        is ChapterPart.ItemList -> part.items.joinToString(" | ") { item -> item.joinToString(" / ", transform = ::wordsOf) }
        else -> error("A block has no $part")
    }

    @Test
    fun `a block stands after the paragraph it names`() {
        fun checklist(place: String) = """{"type":"checklist"$place,"questions":["Q?"]}"""
        assertEquals(listOf("Q?", "One.", "Two."), wordsOf(guide("[${checklist(""","afterParagraph":0""")}]")))
        assertEquals(listOf("One.", "Q?", "Two."), wordsOf(guide("[${checklist(""","afterParagraph":1""")}]")))
        assertEquals(listOf("One.", "Two.", "Q?"), wordsOf(guide("[${checklist("")}]")))
        assertEquals(listOf("One.", "Two.", "Q?"), wordsOf(guide("[${checklist(""","afterParagraph":9""")}]")))
        assertEquals(listOf("a | b", "Q?", "End."), wordsOf(guide("[${checklist(""","afterParagraph":1""")}]", "- a\n- b\n\nEnd.")))
    }

    @Test
    fun `scenes show their titles in bold, their words as story text and the notes under them`() {
        val guide = guide(
            """[{"type":"scenes","question":"Which?","cards":[{"title":"No","lineBefore":"Before.","crossedOutLine":"Old.",
                "scene":"New.\n\nMore.","source":"*Book*","timePoints":[{"title":"May","line":"Rain."}],
                "marks":[{"phrase":"New","note":"Why."}]}]}]""",
            body = "",
        )
        assertEquals(listOf("Which?", "No", "Before.", "Slip\nOld.", "> New. / More. / Book", "May\nRain.", "New\nWhy."), wordsOf(guide))
        val parts = guideText(guide, slip = "Slip").parts.filterIsInstance<ChapterPart.Paragraph>()
        assertTrue(assertIs<TextRun.Words>(parts[1].runs.single()).isBold)
        assertTrue(assertIs<TextRun.Words>(parts[3].runs.last()).isCrossedOut)
    }

    @Test
    fun `a card, a line in time and a marked scene show their rows as lists`() {
        val blocks = """[{"type":"filledCard","name":"Lina","line":"Sixteen","rows":[{"label":"Eyes","text":"Gray","chapter":"Chapter 2"}]},
            {"type":"lineInTime","timePoints":[{"title":"May","line":"Rain."},{"title":"June","line":"Sun.","standsOut":true},{"line":"Fog."}]},
            {"type":"markedScene","scene":"She ran.","marks":[{"phrase":"ran","note":"Fast."}]}]"""
        val expected = listOf("Lina", "Sixteen", "Eyes\nGray / Chapter 2", "May\nRain. | June\nSun. | Fog.", "> She ran.", "ran\nFast.")
        assertEquals(expected, wordsOf(guide(blocks, body = "")))
    }

    @Test
    fun `a block with a picture shows its description, caption and notes`() {
        val blocks = """[{"type":"pictureWithMarks","picture":{"file":"a.webp","width":1,"height":1},"altText":"A wall.",
            "caption":"Here","marks":[{"x":1.5,"y":2,"title":"Spot","note":"She sits.","source":"Me"}]}]"""
        assertEquals(listOf("A wall.", "Here", "Spot\nShe sits. / Me"), wordsOf(guide(blocks, body = "")))
        // Two of the live guides wait for their picture: a block without one shows its notes alone.
        val waiting = """[{"type":"pictureWithMarks","picture":null,"altText":"","caption":"","marks":[{"x":null,"y":null,"title":"A","note":"B"}]}]"""
        assertEquals(listOf("A\nB"), wordsOf(guide(waiting, body = "")))
    }

    @Test
    fun `a block this version doesn't know is left out and the guide still opens`() {
        val blocks = """[{"type":"hologram","beam":1},{"type":"checklist","questions":"broken"},7,{"type":"checklist","questions":["Q?"]}]"""
        assertEquals(listOf("One.", "Two.", "Q?"), wordsOf(guide(blocks)))
        assertEquals(emptyList(), guide(""""none"""").steps.single().readableBlocks)
    }

    @Test
    fun `a guide without blocks has the parts it had`() {
        assertEquals(listOf("One.", "Two."), wordsOf(guide("null")))
        assertFalse(guide("null", example = """{"title":"T","author":"A","text":"W"}""").example!!.isBook)
    }

    @Test
    fun `an extra of the exercise that can't be read never hides the guide`() {
        val guide = guide("null", tryIt = """{"title":"T","text":"Write.","rules":{"odd":1},"sample":4,"limit":null}""")
        assertEquals("Write.", guide.tryIt.text)
    }
}
