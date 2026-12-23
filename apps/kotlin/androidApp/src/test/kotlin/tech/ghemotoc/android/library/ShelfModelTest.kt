/* A bookshelf's page: more stories, taking one off, undoing, moving, and a deleted shelf (APPS-LIB-1). */
package tech.ghemotoc.android.library

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.library.ShelfAnswer
import tech.ghemotoc.ui.library.ShelfModel
import tech.ghemotoc.ui.library.ShelfNotice
import tech.ghemotoc.ui.library.ShelfRefusal

class ShelfModelTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeLibraryDatabase()

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = ShelfModel(scope, signIn, LibraryRepository(database), "night")

    private fun ShelfModel.shownSlugs() = loader.content?.pile?.stories?.map { it.slug }

    private fun ShelfModel.story(slug: String) = loader.content!!.pile.stories.first { it.slug == slug }

    @Test
    fun `a long shelf loads the next stories until the end`() {
        database.onShelf = slugs(45)
        val model = open()
        assertEquals(21, model.shownSlugs()?.size)
        repeat(3) { model.loadMore() }
        assertEquals(slugs(45), model.shownSlugs())
        assertFalse(model.loader.content!!.pile.hasMore)
        // The last press had nothing left to ask for.
        assertEquals(3, database.timesCalled("browse_stories"))
    }

    @Test
    fun `next stories that don't come keep the page and can be asked for again`() {
        database.onShelf = slugs(30)
        val model = open()
        database.failures["browse_stories"] = offline
        model.loadMore()
        assertTrue(model.loader.content!!.pile.hasMoreFailed)
        assertEquals(21, model.shownSlugs()?.size)
        database.failures.clear()
        model.loadMore()
        assertEquals(30, model.shownSlugs()?.size)
    }

    @Test
    fun `coming back to a long shelf keeps the stories already loaded`() {
        database.onShelf = slugs(45)
        val model = open()
        model.loadMore()
        model.loader.refreshQuietly()
        assertEquals(42, model.shownSlugs()?.size)
    }

    @Test
    fun `a removed story goes at once, and undo puts it back`() {
        val model = open()
        val gate = CompletableDeferred<Unit>()
        database.gate = gate
        model.remove(model.story("salt"))
        assertEquals(listOf("poppy"), model.shownSlugs())
        assertEquals(1, model.loader.content?.shelf?.storyCount)
        assertNull(model.notice.value)
        database.gate = null
        gate.complete(Unit)
        val removed = assertIs<ShelfNotice.Removed>(model.notice.value)
        assertEquals("Night", removed.shelfName)
        model.undo(removed)
        assertEquals(listOf("salt", "poppy"), model.shownSlugs())
        assertNull(model.notice.value)
    }

    @Test
    fun `a removal that didn't save brings the story back and says so`() {
        val model = open()
        database.failures["set_story_in_reading_list"] = offline
        model.remove(model.story("salt"))
        assertEquals(listOf("salt", "poppy"), model.shownSlugs())
        assertEquals(ShelfNotice.Failed(ShelfRefusal.NotSaved), model.notice.value)
    }

    @Test
    fun `a story moves onto the other shelf before it leaves this one`() {
        val model = open()
        model.loadOtherShelves()
        val others = assertIs<ScreenState.Ready<List<ShelfAnswer>>>(model.otherShelves.value).value
        assertEquals(listOf("Sea"), others.map { it.name })
        model.move(model.story("salt"), others.single())
        val changes = database.calls.filter { it.name == "set_story_in_reading_list" }
        val sent = changes.map { it.text("list_id") to it.text("is_in") }
        assertEquals(listOf("sea" to "true", "night" to "false"), sent)
        assertEquals("Sea", assertIs<ShelfNotice.Moved>(model.notice.value).shelfName)
    }

    @Test
    fun `a story the other shelf refuses stays where it is`() {
        val model = open()
        model.loadOtherShelves()
        val other = assertIs<ScreenState.Ready<List<ShelfAnswer>>>(model.otherShelves.value).value.single()
        database.failures["set_story_in_reading_list"] = refused("too_many_stories")
        model.move(model.story("salt"), other)
        assertEquals(1, database.timesCalled("set_story_in_reading_list"))
        assertEquals(listOf("salt", "poppy"), model.shownSlugs())
        assertEquals(ShelfNotice.Failed(ShelfRefusal.TooManyStories), model.notice.value)
    }

    @Test
    fun `a shelf deleted while it was open closes its page, a wrong address only says so`() {
        val model = open()
        database.isShelfThere = false
        model.loader.refreshQuietly()
        assertTrue(model.isGone.value)
        val wrongAddress = open()
        assertFalse(wrongAddress.isGone.value)
        assertEquals(ScreenState.Problem(DataProblem.NotFound), wrongAddress.loader.state.value)
    }

    @Test
    fun `signing out takes the shelf off the screen`() {
        val model = open()
        signIn.value = SignInState.SignedOut
        assertEquals(ScreenState.Problem(DataProblem.SignedOut), model.loader.state.value)
    }
}
