/*
 * Tests of which size a window takes (S1-E16-16): SizeChoice.kt in shared/ui.
 * They run here because :shared:ui has no test source set of its own.
 */
package tech.ghemotoc.android.theme

import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.theme.WindowWidth
import tech.ghemotoc.ui.theme.windowWidthOf

class SizeChoiceTest {
    @Test
    fun `a window under 600 takes the phone sizes`() {
        assertEquals(WindowWidth.PHONE, windowWidthOf(DpSize(320.dp, 900.dp)))
        assertEquals(WindowWidth.PHONE, windowWidthOf(DpSize(599.dp, 900.dp)))
    }

    @Test
    fun `a window of 600 to 839 takes the small tablet sizes`() {
        assertEquals(WindowWidth.SMALL_TABLET, windowWidthOf(DpSize(600.dp, 900.dp)))
        assertEquals(WindowWidth.SMALL_TABLET, windowWidthOf(DpSize(839.dp, 900.dp)))
    }

    @Test
    fun `a window from 840 takes the tablet sizes`() {
        assertEquals(WindowWidth.TABLET, windowWidthOf(DpSize(840.dp, 900.dp)))
    }

    @Test
    fun `a phone held sideways keeps the phone sizes`() {
        assertEquals(WindowWidth.PHONE, windowWidthOf(DpSize(915.dp, 412.dp)))
    }
}
