/* When the menu stands at the side, when it may be open, and how covers fill a line (APPS-HUB-7; S1-E16-18g). */
package tech.ghemotoc.android.components

import androidx.compose.runtime.getValue
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.ui.components.canOpenSideMenu
import tech.ghemotoc.ui.components.hasHeadBeside
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.stories.wholeCoverGap

class WindowShapeTest {
    private fun window(width: Int, height: Int) = DpSize(width.dp, height.dp)

    @Test
    fun `an upright phone has the tabs at the foot and the story's head under its cover`() {
        listOf(window(320, 640), window(360, 800), window(412, 915), window(448, 998)).forEach { phone ->
            assertFalse(hasSideMenu(phone))
            assertFalse(hasHeadBeside(phone))
        }
    }

    @Test
    fun `a phone held sideways keeps the tabs at the foot`() {
        assertFalse(hasSideMenu(window(915, 412)))
        assertTrue(hasHeadBeside(window(915, 412)))
    }

    @Test
    fun `an upright tablet and an open foldable have the narrow menu only`() {
        listOf(window(640, 1024), window(800, 1280), window(802, 802)).forEach { tablet ->
            assertTrue(hasSideMenu(tablet))
            assertFalse(canOpenSideMenu(tablet))
        }
    }

    @Test
    fun `a tablet held sideways has room for the open menu`() {
        listOf(window(1024, 640), window(1024, 768), window(1280, 800), window(1600, 900)).forEach { wide ->
            assertTrue(hasSideMenu(wide))
            assertTrue(canOpenSideMenu(wide))
        }
    }

    @Test
    fun `a narrow half of a tablet's screen is laid out like a phone`() {
        assertFalse(hasSideMenu(window(400, 800)))
    }

    @Test
    fun `seven whole covers fill the page's column`() {
        assertEquals(8.dp, wholeCoverGap(room = 720.dp, cover = 96.dp, least = 8.dp))
    }

    @Test
    fun `a narrower line shows fewer whole covers and shares the rest between them`() {
        // Six covers of 96 leave 80, shared by five gaps.
        assertEquals(16.dp, wholeCoverGap(room = 656.dp, cover = 96.dp, least = 8.dp))
        assertEquals(8.dp, wholeCoverGap(room = 100.dp, cover = 96.dp, least = 8.dp))
    }
}
