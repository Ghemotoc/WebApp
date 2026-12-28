/*
 * Plays and poems as the reader lays them out (APPS-HUB-3; the website's playScript.test.ts and
 * poemStanzas.test.ts).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import tech.ghemotoc.ui.reader.PlayPart
import tech.ghemotoc.ui.reader.PoemPart
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.plainText
import tech.ghemotoc.ui.reader.playParts
import tech.ghemotoc.ui.reader.poemParts

class ReadingLayoutsTest {
    private fun play(markdown: String) = playParts(chapterParts(markdown))

    private fun poem(markdown: String, isCentred: Boolean = false, hasNumbers: Boolean = false) =
        poemParts(chapterParts(markdown), isCentred, hasNumbers).filterIsInstance<PoemPart.Stanza>()

    @Test
    fun `a bold name with its colon inside or after it opens a speech`() {
        listOf("**Mara:** Who is there?", "**Mara**: Who is there?").forEach { markdown ->
            val speech = assertIs<PlayPart.Speech>(play(markdown).single())
            assertEquals("Mara", speech.name)
            assertEquals("Who is there?", speech.line.plainText)
        }
    }

    @Test
    fun `bold words without a colon, or a name too long, are ordinary text`() {
        assertIs<PlayPart.Other>(play("**Mara** waits.").single())
        assertIs<PlayPart.Other>(play("**${"M".repeat(41)}:** Hello").single())
    }

    @Test
    fun `an italic paragraph is a direction, with a bold name in it too`() {
        val parts = play("## Act one\n\n*A kitchen.*\n\n*Enter **Mara**, wet.*\n\n**Mara:** *softly* No.")
        assertIs<PlayPart.Direction>(parts[1])
        assertIs<PlayPart.Direction>(parts[2])
        assertIs<PlayPart.Speech>(parts[3])
    }

    @Test
    fun `each paragraph is a stanza and each new line a line`() {
        val stanzas = poem("one  \ntwo\nthree\n\nfour")
        assertEquals(listOf(1, 2), stanzas.map { it.number })
        assertEquals(listOf("one", "two", "three"), stanzas[0].lines.map { it.runs.plainText })
    }

    @Test
    fun `spaces in front become indent steps, except in a centred poem`() {
        val deep = "\u00A0".repeat(9)
        assertEquals(listOf(3, 0), poem("${deep}in\nout").single().lines.map { it.indentSteps })
        assertEquals(4, poem("\u00A0".repeat(40) + "far").single().lines.single().indentSteps)
        val centred = poem("${deep}in", isCentred = true).single().lines.single()
        assertEquals(0, centred.indentSteps)
        assertEquals("in", centred.runs.plainText)
    }

    @Test
    fun `every fifth line has its number, and a new title starts again`() {
        val six = (1..6).joinToString("\n") { "line $it" }
        val numbers = poem("$six\n\n### Second\n\n$six", hasNumbers = true).flatMap { it.lines }.mapNotNull { it.shownNumber }
        assertEquals(listOf(5, 5), numbers)
        assertEquals(0, poem(six).single().lines.count { it.shownNumber != null })
    }
}
