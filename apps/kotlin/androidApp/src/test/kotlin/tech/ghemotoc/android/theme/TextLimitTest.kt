/*
 * Tests where interface text stops growing (S1-E16-19).
 * Who calls it: the Android unit tests. Story text has its own test, ReadingTextStyleTest.
 */
package tech.ghemotoc.android.theme

import androidx.compose.ui.unit.Density
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertSame
import tech.ghemotoc.ui.theme.sharedTextSize
import tech.ghemotoc.ui.theme.withTextLimit

class TextLimitTest {
    @Test
    fun `text up to 2 times its size follows the phone`() {
        val phone = Density(density = 3f, fontScale = 2f)
        assertSame(phone, withTextLimit(phone))
    }

    @Test
    fun `text stops at 2 times its size when the phone asks for more`() {
        val limited = withTextLimit(Density(density = 3f, fontScale = 3.1f))
        assertEquals(2f, limited.fontScale)
        assertEquals(3f, limited.density)
    }

    @Test
    fun `words side by side keep their size when the longest one fits`() {
        assertEquals(16f, sharedTextSize(size = 16f, widest = 80f, room = 90f, smallest = 12f))
    }

    @Test
    fun `words side by side get smaller together when one does not fit, but never under their normal size`() {
        assertEquals(14f, sharedTextSize(size = 16f, widest = 80f, room = 70f, smallest = 12f))
        assertEquals(12f, sharedTextSize(size = 16f, widest = 80f, room = 20f, smallest = 12f))
    }
}
