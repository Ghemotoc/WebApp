/*
 * Amounts and times in recipes, and the addresses of music and video cards (APPS-HUB-3).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.reader.TimeParts
import tech.ghemotoc.ui.reader.cardAddress
import tech.ghemotoc.ui.reader.quantityText
import tech.ghemotoc.ui.reader.timeParts

class LayoutPartsTest {
    @Test
    fun `an amount has no more decimals than a cook needs`() {
        assertEquals("250", quantityText(250.4, "en"))
        assertEquals("1.5", quantityText(1.5, "en"))
        assertEquals("2", quantityText(2.0, "en"))
        assertEquals("0.33", quantityText(1.0 / 3, "en"))
    }

    @Test
    fun `amounts use a comma in every language but English`() {
        assertEquals("0,25", quantityText(0.25, "ro"))
        assertEquals("1,5", quantityText(1.5, "sv"))
    }

    @Test
    fun `a long time is split into days, hours and minutes`() {
        assertEquals(TimeParts(0, 1, 20), timeParts(80))
        assertEquals(TimeParts(1, 2, 0), timeParts(1560))
        assertEquals(TimeParts(0, 0, 0), timeParts(0))
    }

    @Test
    fun `each card opens its service's own page`() {
        assertEquals("https://www.youtube.com/watch?v=abc", cardAddress("youtube", "abc"))
        assertEquals("https://vimeo.com/123", cardAddress("vimeo", "123"))
        assertEquals("https://vimeo.com/123/a1b2c3", cardAddress("vimeo", "123?h=a1b2c3"))
        assertEquals("https://www.loom.com/share/xyz", cardAddress("loom", "xyz"))
        assertEquals("https://open.spotify.com/track/1", cardAddress("spotify", "track/1"))
        assertEquals("https://music.apple.com/ro/album/1?i=2", cardAddress("apple_music", "ro/album/1?i=2"))
    }

    @Test
    fun `a service this version doesn't know opens nothing`() {
        assertNull(cardAddress("a_new_service", "abc"))
        assertNull(cardAddress("youtube", null))
    }
}
