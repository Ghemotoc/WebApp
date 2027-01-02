/*
 * Plays, poems, songs, audio dramas and film scripts as the reader lays them out (APPS-HUB-3,
 * S1-E16-90; the website's playScript.test.ts, poemStanzas.test.ts and filmScript.test.ts).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import tech.ghemotoc.core.rules.ScriptKind
import tech.ghemotoc.core.rules.SoundKind
import tech.ghemotoc.ui.passage.ShownText
import tech.ghemotoc.ui.passage.startsIn
import tech.ghemotoc.ui.reader.PlayPart
import tech.ghemotoc.ui.reader.PoemPart
import tech.ghemotoc.ui.reader.ScriptGap
import tech.ghemotoc.ui.reader.ScriptPart
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.plainText
import tech.ghemotoc.ui.reader.playParts
import tech.ghemotoc.ui.reader.poemParts
import tech.ghemotoc.ui.reader.scriptGap
import tech.ghemotoc.ui.reader.scriptParts
import tech.ghemotoc.ui.reader.soundLine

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

    @Test
    fun `a song's part has its name, which is no line of it`() {
        val song = poem("**[Verse 1]**\\\nRain on the roof\\\nall night\n\n**\\[Chorus\\]**\nStay\n\n[…]\nand go", hasNumbers = true)
        assertEquals(listOf("Verse 1", "Chorus", null), song.map { it.name })
        assertEquals(listOf("Rain on the roof", "all night"), song[0].lines.map { it.runs.plainText })
        // Verse 1 and the chorus hold three lines, so the last stanza's second line is the fifth.
        assertEquals(listOf(null, 5), song[2].lines.map { it.shownNumber })
    }

    private fun sound(markdown: String) = soundLine(chapterParts(markdown).single())

    @Test
    fun `a bold word for sound or music in brackets opens a line that is heard`() {
        val knocks = sound("**[Sunet]** Three *slow* knocks.")
        assertEquals(SoundKind.SOUND, knocks?.kind)
        assertEquals("Sunet", knocks?.word)
        assertEquals("Three slow knocks.", knocks?.line?.plainText)
        assertEquals(SoundKind.MUSIC, sound("**[Music]** An old radio.")?.kind)
    }

    @Test
    fun `a character called Music still speaks, and other brackets stay as they are`() {
        assertNull(sound("**MUSIC:** I am here."))
        assertNull(sound("**[Mara]** waits."))
        assertNull(sound("[Sound] not bold"))
    }

    private val film = scriptParts(
        chapterParts("## Cut to:\n\n### Int. kitchen\n\nA clock.\n\n**Mara**\n\n> (quietly)\n>\n> I can't.\n\n**Mara** waits.\n\n- a cup"),
    )

    @Test
    fun `a film script has its six kinds of line`() {
        val kinds = film.map { (it as? ScriptPart.Line)?.kind }
        val spoken = listOf(ScriptKind.TRANSITION, ScriptKind.SCENE, ScriptKind.ACTION, ScriptKind.CHARACTER)
        assertEquals(spoken + listOf(null, ScriptKind.ACTION, null), kinds)
        val speech = assertIs<ScriptPart.Speech>(film[4])
        assertEquals(listOf(ScriptKind.BRACKET, ScriptKind.DIALOGUE), speech.lines.map { (it as ScriptPart.Line).kind })
        assertIs<ScriptPart.Other>(film.last())
    }

    @Test
    fun `a speech stands right under its speaker and a scene has the most room`() {
        val gaps = film.indices.map { scriptGap(film[it], film.getOrNull(it + 1)) }
        val first = listOf(ScriptGap.ABOVE_SCENE, ScriptGap.UNDER_SCENE, ScriptGap.LINES, ScriptGap.NONE)
        assertEquals(first + List(3) { ScriptGap.LINES }, gaps)
    }

    @Test
    fun `a name drawn in capitals is found in the writer's text`() {
        assertEquals(listOf<Int?>(0), startsIn("Mara", listOf(ShownText("MARA"))))
        // The same letters as written still win over other capitals.
        assertEquals(listOf<Int?>(6), startsIn("RAIN, rain", listOf(ShownText("rain"))))
    }
}
