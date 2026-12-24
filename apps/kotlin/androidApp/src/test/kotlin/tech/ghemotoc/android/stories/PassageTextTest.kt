/* A quoted poem keeps its lines and prose doesn't get any (S1-E16-18a). */
package tech.ghemotoc.android.stories

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.ui.stories.hasOwnLines

class PassageTextTest {
    @Test
    fun `a poem has its own lines`() {
        assertTrue(hasOwnLines("The first line,\nthe second."))
    }

    @Test
    fun `a paragraph is one line, also with an empty line after it`() {
        assertFalse(hasOwnLines("A paragraph of prose.\n"))
    }
}
