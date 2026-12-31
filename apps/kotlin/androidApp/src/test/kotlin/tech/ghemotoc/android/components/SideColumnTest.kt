/* The list beside a page: open until the person closes it, and still closed the next time (S1-E16-33). */
package tech.ghemotoc.android.components

import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.ui.components.SideColumnMemory
import tech.ghemotoc.ui.components.hasRoomForColumn
import tech.ghemotoc.ui.platform.DeviceNotes

/** A device's notes in memory. */
private class NotesInMemory : DeviceNotes {
    private val texts = mutableMapOf<String, String>()

    override fun read(name: String): String? = texts[name]

    override fun write(name: String, text: String?) {
        if (text == null) texts.remove(name) else texts[name] = text
    }
}

class SideColumnTest {
    private val notes = NotesInMemory()

    @Test
    fun `there is room for the list from 1000 wide`() {
        assertTrue(hasRoomForColumn(DpSize(1000.dp, 700.dp)))
        assertFalse(hasRoomForColumn(DpSize(999.dp, 700.dp)))
        assertFalse(hasRoomForColumn(DpSize(1000.dp, 400.dp)), "A phone held sideways is too low.")
    }

    @Test
    fun `the list is open the first time and stays closed once the person closed it`() {
        assertFalse(SideColumnMemory(notes, "stories").isClosed)
        SideColumnMemory(notes, "stories").turn()
        assertTrue(SideColumnMemory(notes, "stories").isClosed)
        SideColumnMemory(notes, "stories").turn()
        assertFalse(SideColumnMemory(notes, "stories").isClosed)
    }

    @Test
    fun `closing one list leaves the others open`() {
        SideColumnMemory(notes, "stories").turn()
        assertFalse(SideColumnMemory(notes, "chats").isClosed)
    }
}
