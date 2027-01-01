/*
 * The shelves in a tablet's menu (S1-E16-57): which three stand there, and in which order.
 */
package tech.ghemotoc.android.menu

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.library.ShelfAnswer
import tech.ghemotoc.ui.menu.MenuShelves
import tech.ghemotoc.ui.platform.DeviceNotes

/** Five shelves as the database gives them: changed last first. */
private val fiveShelves = listOf("a", "b", "c", "d", "e").joinToString(",", "[", "]") { id ->
    """{"id":"$id","name":"Shelf $id","is_own":true,"story_count":2}"""
}

/** Notes that live as long as the test. */
private class MemoryNotes : DeviceNotes {
    val kept = mutableMapOf<String, String>()

    override fun read(name: String): String? = kept[name]

    override fun write(name: String, text: String?) {
        if (text == null) kept.remove(name) else kept[name] = text
    }
}

class MenuShelvesTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeHomeDatabase(mutableMapOf("my_reading_lists" to fiveShelves))
    private val notes = MemoryNotes()
    private val menu = newMenu()

    private fun newMenu() = MenuShelves(scope, signIn, LibraryRepository(database), notes)

    private fun MenuShelves.ids() = shown.value.map { it.id }

    private fun shelf(id: String, name: String = "Shelf $id", isOwn: Boolean = true) =
        ShelfAnswer(id, name, isOwn = isOwn, storyCount = 2)

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `before any shelf is opened the three that changed last stand there`() {
        assertEquals(listOf("a", "b", "c"), menu.ids())
    }

    @Test
    fun `a shelf opened from the Library stands first`() {
        menu.opened(shelf("e"))
        assertEquals("e", menu.ids().first())
        assertEquals(3, menu.ids().size)
    }

    @Test
    fun `pressing a row never moves the rows`() {
        menu.opened(shelf("c"))
        assertEquals(listOf("a", "b", "c"), menu.ids())
    }

    @Test
    fun `a new shelf pushes out the one opened longest ago`() {
        listOf("a", "b", "c", "a").forEach { menu.opened(shelf(it)) }
        menu.opened(shelf("d"))
        assertEquals(listOf("d", "a", "c"), menu.ids())
    }

    @Test
    fun `the device remembers the shelves after the app closes`() {
        menu.opened(shelf("d"))
        menu.opened(shelf("e"))
        assertEquals(listOf("e", "d", "a"), newMenu().ids())
    }

    @Test
    fun `the device keeps no names`() {
        menu.opened(shelf("d"))
        assertTrue(notes.kept.values.none { "Shelf" in it })
    }

    @Test
    fun `a renamed shelf shows its new name`() {
        menu.opened(shelf("a", name = "Winter"))
        assertEquals("Winter", menu.shown.value.first().name)
    }

    @Test
    fun `a deleted shelf makes room for the next one`() {
        menu.gone("a")
        assertEquals(listOf("b", "c", "d"), menu.ids())
    }

    @Test
    fun `the shelf of another member never enters the menu`() {
        menu.opened(shelf("other", isOwn = false))
        assertEquals(listOf("a", "b", "c"), menu.ids())
    }

    @Test
    fun `a visitor has no shelves and nothing is asked for them`() {
        database.asked.clear()
        signIn.value = SignInState.SignedOut
        assertEquals(emptyList(), menu.ids())
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `a lost connection keeps the rows`() {
        database.problems["my_reading_lists"] = DataProblem.Offline
        menu.refresh()
        assertEquals(listOf("a", "b", "c"), menu.ids())
    }

    @Test
    fun `a folded group stays folded after the app closes`() {
        menu.turnFold()
        assertTrue(newMenu().isFolded)
    }
}
