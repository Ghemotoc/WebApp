/* New shelf and Edit shelf (APPS-LIB-1). */
package tech.ghemotoc.android.library

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.library.EditShelfModel
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.library.NewShelfModel
import tech.ghemotoc.ui.library.ShelfRefusal

class ShelfFormsTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeLibraryDatabase()
    private val repository = LibraryRepository(database)
    private var timesMade = 0
    private val newShelf = NewShelfModel(scope, repository, onMade = { timesMade++ })

    @AfterTest
    fun stop() = scope.cancel()

    private fun edit() = EditShelfModel(scope, signIn, repository, "night")

    @Test
    fun `a shelf without a name asks for one and sends nothing`() {
        newShelf.typeName("   ")
        newShelf.create()
        assertEquals(ShelfRefusal.NameLength, newShelf.state.value.refusal)
        assertEquals(0, database.timesCalled("create_reading_list"))
        newShelf.typeName("a".repeat(61))
        assertNull(newShelf.state.value.refusal)
        newShelf.create()
        assertEquals(ShelfRefusal.NameLength, newShelf.state.value.refusal)
    }

    @Test
    fun `a new shelf is sent once, tidied, and closes the sheet`() {
        val gate = CompletableDeferred<Unit>()
        database.gate = gate
        newShelf.typeName("  Set in   Romania ")
        newShelf.create()
        newShelf.create()
        assertTrue(newShelf.state.value.isBusy)
        gate.complete(Unit)
        assertTrue(newShelf.state.value.isDone)
        assertEquals("Set in Romania", database.calls.single().text("list_name"))
        assertEquals(1, timesMade)
        newShelf.startAgain()
        assertEquals("", newShelf.state.value.name)
        assertFalse(newShelf.state.value.isDone)
    }

    @Test
    fun `a taken name keeps the sheet open with what was typed`() {
        database.failures["create_reading_list"] = refused("name_taken")
        newShelf.typeName("Night")
        newShelf.create()
        assertEquals("Night", newShelf.state.value.name)
        assertEquals(ShelfRefusal.NameTaken, newShelf.state.value.refusal)
        assertFalse(newShelf.state.value.isDone)
        assertEquals(0, timesMade)
    }

    @Test
    fun `who sees a shelf is a choice only from 18`() {
        assertTrue(edit().loader.content!!.mayBePublic)
        database.answers["age_band"] = "\"16_to_17\""
        assertFalse(edit().loader.content!!.mayBePublic)
    }

    @Test
    fun `done without a change closes the page and saves nothing`() {
        val model = edit()
        model.finish()
        assertTrue(model.state.value.isClosed)
        assertEquals(0, database.timesCalled("update_reading_list"))
    }

    @Test
    fun `done with a new name saves it and closes`() {
        val model = edit()
        model.typeName("Late night")
        model.finish()
        assertTrue(model.state.value.isClosed)
        assertEquals("Late night", database.shelfName)
    }

    @Test
    fun `a name that didn't save keeps the page open`() {
        val model = edit()
        database.failures["update_reading_list"] = offline
        model.typeName("Late night")
        model.finish()
        assertFalse(model.state.value.isClosed)
        assertEquals(ShelfRefusal.NotSaved, model.state.value.refusal)
        assertEquals("Late night", model.state.value.name)
    }

    @Test
    fun `a story leaves the list once it is saved, and stays when it isn't`() {
        val model = edit()
        val salt = model.loader.content!!.shelf.entries.first()
        database.failures["set_story_in_reading_list"] = offline
        model.remove(salt)
        assertEquals(2, model.loader.content?.shelf?.entries?.size)
        database.failures.clear()
        model.remove(salt)
        assertEquals(listOf("poppy"), model.loader.content?.shelf?.entries?.map { it.slug })
        assertEquals(1, model.loader.content?.shelf?.storyCount)
    }

    @Test
    fun `making a shelf public shows it and sends only that`() {
        val model = edit()
        model.setPublic(true)
        assertTrue(model.loader.content!!.shelf.isPublic)
        val sent = database.calls.last()
        assertEquals("true", sent.text("make_public"))
        assertNull(sent.text("new_name"))
        model.setPublic(true)
        assertEquals(1, database.timesCalled("update_reading_list"))
    }

    @Test
    fun `deleting a shelf closes the page`() {
        val model = edit()
        model.delete()
        assertFalse(database.isShelfThere)
        assertTrue(model.state.value.isClosed)
    }
}
