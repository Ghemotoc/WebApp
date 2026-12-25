/*
 * The addresses of music and video cards (APPS-HUB-3).
 */
package tech.ghemotoc.android.reader

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.reader.cardAddress

class CardAddressTest {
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
