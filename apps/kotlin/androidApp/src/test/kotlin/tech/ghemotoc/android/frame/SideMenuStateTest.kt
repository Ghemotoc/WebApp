/* The menu of a tablet: open until the person closes it, and still closed the next time (S1-E16-18g). */
package tech.ghemotoc.android.frame

import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.platform.DeviceNotes

/** A device's notes in memory. */
private class FakeNotes : DeviceNotes {
    private val texts = mutableMapOf<String, String>()

    override fun read(name: String): String? = texts[name]

    override fun write(name: String, text: String?) {
        if (text == null) texts.remove(name) else texts[name] = text
    }
}

class SideMenuStateTest {
    private val sideways = DpSize(1280.dp, 800.dp)
    private val upright = DpSize(800.dp, 1280.dp)
    private val phone = DpSize(412.dp, 915.dp)
    private val notes = FakeNotes()

    @Test
    fun `it is open the first time`() {
        assertEquals(SideMenu.Open, sideMenuFor(sideways, SideMenuMemory(notes).isClosed))
    }

    @Test
    fun `once closed it is still closed the next time the app opens`() {
        SideMenuMemory(notes).turn()
        assertEquals(SideMenu.Narrow, sideMenuFor(sideways, SideMenuMemory(notes).isClosed))
    }

    @Test
    fun `one more tap opens it again for good`() {
        SideMenuMemory(notes).turn()
        SideMenuMemory(notes).turn()
        assertEquals(SideMenu.Open, sideMenuFor(sideways, SideMenuMemory(notes).isClosed))
    }

    @Test
    fun `an upright tablet has the narrow menu and a phone none, closed or not`() {
        listOf(true, false).forEach { isClosed ->
            assertEquals(SideMenu.Narrow, sideMenuFor(upright, isClosed))
            assertEquals(SideMenu.None, sideMenuFor(phone, isClosed))
        }
    }
}
