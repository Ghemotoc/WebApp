/* How long ago a chapter came out, in the largest unit it has reached (APPS-HUB-1). */
package tech.ghemotoc.android.stories

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.time.Duration.Companion.days
import kotlin.time.Duration.Companion.hours
import kotlin.time.Duration.Companion.minutes
import kotlin.time.Duration.Companion.seconds
import tech.ghemotoc.ui.stories.Ago
import tech.ghemotoc.ui.stories.AgoUnit
import tech.ghemotoc.ui.stories.agoFor
import tech.ghemotoc.ui.stories.metaLine

class TimeAgoTest {
    @Test
    fun `a time is told in its largest unit, rounded down`() {
        assertEquals(Ago(1, AgoUnit.MINUTES), agoFor(119.seconds))
        assertEquals(Ago(23, AgoUnit.HOURS), agoFor(23.hours + 59.minutes))
        assertEquals(Ago(6, AgoUnit.DAYS), agoFor(6.days))
        assertEquals(Ago(4, AgoUnit.WEEKS), agoFor(29.days))
        assertEquals(Ago(12, AgoUnit.MONTHS), agoFor(364.days))
        assertEquals(Ago(2, AgoUnit.YEARS), agoFor(800.days))
    }

    @Test
    fun `under a minute, or on a phone whose clock is behind, it is just now`() {
        assertNull(agoFor(59.seconds))
        assertNull(agoFor((-5).minutes))
    }

    @Test
    fun `missing facts leave no stray middot`() {
        assertEquals("inkwolf · 3 chapters", metaLine("inkwolf", "3 chapters", null))
    }
}
