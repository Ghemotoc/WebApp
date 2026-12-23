/* When the tabs move to the side and a page splits, for the sizes on the canvas (APPS-HUB-7). */
package tech.ghemotoc.android.components

import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.hasTwoColumns

class WindowShapeTest {
    private fun window(width: Int, height: Int) = DpSize(width.dp, height.dp)

    @Test
    fun `an upright phone keeps the bottom bar and one column`() {
        listOf(window(320, 640), window(360, 800), window(412, 915), window(448, 998)).forEach { phone ->
            assertFalse(hasSideMenu(phone))
            assertFalse(hasTwoColumns(phone))
        }
    }

    @Test
    fun `a phone held sideways keeps the bottom bar and splits the page`() {
        assertFalse(hasSideMenu(window(915, 412)))
        assertTrue(hasTwoColumns(window(915, 412)))
    }

    @Test
    fun `an upright tablet has the side menu and one column`() {
        listOf(window(640, 1024), window(800, 1280)).forEach { tablet ->
            assertTrue(hasSideMenu(tablet))
            assertFalse(hasTwoColumns(tablet))
        }
    }

    @Test
    fun `an open foldable and a tablet held sideways have both`() {
        listOf(window(802, 802), window(1024, 640), window(1024, 768), window(1280, 800), window(1600, 900)).forEach { wide ->
            assertTrue(hasSideMenu(wide))
            assertTrue(hasTwoColumns(wide))
        }
    }

    @Test
    fun `a narrow half of a tablet's screen is laid out like a phone`() {
        assertFalse(hasSideMenu(window(400, 800)))
        assertFalse(hasTwoColumns(window(400, 800)))
    }
}
