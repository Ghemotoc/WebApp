/*
 * Tests of which size a window takes (S1-E16-16): SizeChoice.kt in shared/ui.
 * They run here because :shared:ui has no test source set of its own.
 */
package tech.ghemotoc.android.theme

import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.theme.WindowWidth
import tech.ghemotoc.ui.theme.windowWidthOf

class SizeChoiceTest {
    @Test
    fun `a window under 600 takes the phone sizes`() {
        assertEquals(WindowWidth.PHONE, windowWidthOf(320.dp))
        assertEquals(WindowWidth.PHONE, windowWidthOf(599.dp))
    }

    @Test
    fun `a window of 600 to 839 takes the small tablet sizes`() {
        assertEquals(WindowWidth.SMALL_TABLET, windowWidthOf(600.dp))
        assertEquals(WindowWidth.SMALL_TABLET, windowWidthOf(839.dp))
    }

    @Test
    fun `a window from 840 takes the tablet sizes`() {
        assertEquals(WindowWidth.TABLET, windowWidthOf(840.dp))
    }
}
