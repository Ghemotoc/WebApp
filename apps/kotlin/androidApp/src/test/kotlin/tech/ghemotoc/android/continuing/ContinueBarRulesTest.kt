/*
 * Where the bar above a phone's tabs belongs, and how it learns the time left (S1-E16-48). What it
 * looks like and does is in pictures/ContinueBarWalk.kt.
 */
package tech.ghemotoc.android.continuing

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.continuing.ChapterMinutes
import tech.ghemotoc.ui.continuing.hasContinueBar
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.stories.withoutLastWordAlone

private const val CHAPTER = """{"story":{"slug":"salt","title":"The Salt Mine Choir","language_code":"en",
    "writer":{"display_name":"inkwolf","handle":"inkwolf"}},"id":"id-2","code":"c-2","title":"","number":2,"total":5,
    "minutes_to_read":9,"needs_sign_in":false,"is_teaser":false,"text_continues":false,"body":"The lamp went out."}"""

class ContinueBarRulesTest {
    private val database = FakeHomeDatabase(mutableMapOf("get_chapter" to CHAPTER))
    private val minutes = ChapterMinutes(database)

    @Test
    fun `on a phone every tab but Home has room for the bar`() {
        val tabs = TopLevelDestination.entries.filter { hasContinueBar(it, SideMenu.None, isPhoneWindow = true) }
        assertEquals(TopLevelDestination.entries - TopLevelDestination.Home, tabs)
    }

    @Test
    fun `beside a menu or on a wide window there is no bar`() {
        val library = TopLevelDestination.Library
        (SideMenu.entries - SideMenu.None).forEach { assertEquals(false, hasContinueBar(library, it, isPhoneWindow = true)) }
        assertEquals(false, hasContinueBar(library, SideMenu.None, isPhoneWindow = false))
    }

    @Test
    fun `a chapter's minutes are asked for once`() = runBlocking {
        assertNull(minutes.known("salt", "c-2"))
        repeat(2) { assertEquals(9, minutes.read("salt", "c-2")) }
        assertEquals(9, minutes.known("salt", "c-2"))
        assertEquals(listOf("get_chapter"), database.asked)
    }

    @Test
    fun `without an answer the time is unknown and is asked for again`() = runBlocking {
        database.problems["get_chapter"] = DataProblem.Offline
        assertNull(minutes.read("salt", "c-2"))
        database.problems.clear()
        assertEquals(9, minutes.read("salt", "c-2"))
    }

    @Test
    fun `a short last word takes the word before it along to the next line`() {
        assertEquals("The Salt Mine\u00A0Choir", "The Salt Mine Choir".withoutLastWordAlone())
    }

    @Test
    fun `two words or a long pair stay as they are`() {
        listOf("Poppy", "Harbor lights", "The Cartographer's Long Winter", "").forEach {
            assertEquals(it, it.withoutLastWordAlone())
        }
    }
}
