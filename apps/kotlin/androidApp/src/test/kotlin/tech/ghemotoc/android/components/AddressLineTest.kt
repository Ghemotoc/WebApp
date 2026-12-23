/*
 * Tests of onOwnLine: an email address stands on its own line (S1-E16-21).
 * Who runs it: Gradle (:androidApp:testDebugUnitTest).
 */
package tech.ghemotoc.android.components

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.components.onOwnLine

class AddressLineTest {
    @Test
    fun `an address inside a sentence gets its own line with its full stop`() {
        assertEquals("Sent to\na@b.ro.\nThey open it.", onOwnLine("a@b.ro", "Sent to a@b.ro. They open it."))
    }

    @Test
    fun `a sentence without an address stays as it is`() {
        assertEquals("Sent to .", onOwnLine("", "Sent to ."))
    }
}
