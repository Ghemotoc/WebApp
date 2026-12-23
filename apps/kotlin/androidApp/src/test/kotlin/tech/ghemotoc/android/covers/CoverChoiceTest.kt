/*
 * The cover rules in :shared:ui give the same covers as the website (APPS-HUB-1).
 * The expected patterns were worked out with the website's own automaticDesignChoices()
 * (src/components/covers/automaticCover.ts), so a change on either side shows here.
 */
package tech.ghemotoc.android.covers

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.core.rules.CoverTitleFont
import tech.ghemotoc.core.rules.CoverTitleLook
import tech.ghemotoc.ui.covers.CoverColour
import tech.ghemotoc.ui.covers.CoverPattern
import tech.ghemotoc.ui.covers.CoverSource
import tech.ghemotoc.ui.covers.CoverUpload
import tech.ghemotoc.ui.covers.automaticPatterns
import tech.ghemotoc.ui.covers.coverFor
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.covers.coversForRow

class CoverChoiceTest {
    private val websiteChoices = mapOf(
        "8f0c2b1e-1111-4a2b-9c3d-000000000001" to "dots,stripes,waves",
        "8f0c2b1e-1111-4a2b-9c3d-000000000002" to "stripes,dots,grid",
        "c56a4180-65aa-42ec-a945-5fd21dec0538" to "waves,dots,waves",
        "00000000-0000-0000-0000-000000000000" to "waves,twotone,stripes",
        "7d444840-9dc0-11d1-b245-5ffdce74fad2" to "sparkles,stripes,dots",
    )

    private val drawn = CoverSource(
        storyId = "8f0c2b1e-1111-4a2b-9c3d-000000000001",
        isDrawn = true,
        design = "arches",
        background = "green",
        accent = "yellow",
        style = "initial",
        titleFont = "sans",
    )

    @Test
    fun `a story gets the same automatic patterns as on the website`() {
        for ((storyId, expected) in websiteChoices) {
            assertEquals(expected, automaticPatterns(storyId).joinToString(",") { it.key })
        }
    }

    @Test
    fun `two neighbours in a row never share a pattern`() {
        val sameStories = List(5) { CoverSource("c56a4180-65aa-42ec-a945-5fd21dec0538") }
        coversForRow(sameStories).zipWithNext { left, right -> assertNotEquals(left.pattern, right.pattern) }
    }

    @Test
    fun `a cover the writer drew is kept as drawn`() {
        val cover = coverFor(drawn)
        assertEquals(CoverPattern.ARCHES, cover.pattern)
        assertEquals(CoverColour.GREEN, cover.background)
        assertEquals(CoverColour.YELLOW, cover.accent)
        assertEquals(CoverTitleLook.INITIAL, cover.look)
        assertEquals(CoverTitleFont.SANS, cover.font)
    }

    @Test
    fun `a plain drawn cover has no pattern`() {
        assertNull(coverFor(drawn.copy(design = "plain")).pattern)
    }

    @Test
    fun `an undrawn cover or an unknown colour shows the automatic cover`() {
        val automatic = coverFor(CoverSource(drawn.storyId))
        assertEquals(CoverPattern.DOTS, automatic.pattern)
        assertEquals(CoverPattern.DOTS, coverFor(drawn.copy(isDrawn = false)).pattern)
        assertEquals(CoverPattern.DOTS, coverFor(drawn.copy(background = "tartan")).pattern)
        assertTrue(automatic.pattern!!.isAutomatic)
    }

    @Test
    fun `an uploaded cover keeps an automatic one behind it`() {
        val uploaded = CoverSource(drawn.storyId, style = "picture", uploadedFor = "under-the-lift")
        val cover = coverFor(uploaded)
        assertEquals(CoverUpload("under-the-lift", hasLabel = true), cover.upload)
        assertEquals(CoverPattern.DOTS, cover.pattern)
        assertEquals(cover, coversForRow(listOf(uploaded)).single())
        // A Custom cover, and one saved before the looks came, are the picture alone.
        for (style in listOf("custom", null)) {
            assertEquals(false, coverFor(uploaded.copy(style = style)).upload?.hasLabel)
        }
        assertNull(coverFor(drawn).upload)
    }

    @Test
    fun `a writer without a pen name shows as their username`() {
        assertEquals("@inkwolf", coverWriterName("inkwolf", "inkwolf"))
        assertEquals("Ada Ink", coverWriterName("inkwolf", " Ada Ink "))
    }
}
