/* A file's size in words, as the website writes it (S1-E16-100; fileSize.ts). */
package tech.ghemotoc.android.components

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.components.fileSizeText

class FileSizeTest {
    /** The size with an ordinary space, which is easier to read here. */
    private fun size(bytes: Long, language: String = "en") = fileSizeText(bytes, language).replace('\u00A0', ' ')

    @Test
    fun `under a megabyte the size is in whole kilobytes, at least one`() {
        assertEquals("1 kB", size(0))
        assertEquals("48 kB", size(48_200))
        assertEquals("1000 kB", size(999_999))
    }

    @Test
    fun `from a megabyte it has one decimal, unless that is a zero`() {
        assertEquals("1 MB", size(1_000_000))
        assertEquals("2.4 MB", size(2_440_000))
        assertEquals("2,4 MB", size(2_440_000, "ro"))
        assertEquals("12 Mo", size(12_000_000, "fr"))
    }
}
