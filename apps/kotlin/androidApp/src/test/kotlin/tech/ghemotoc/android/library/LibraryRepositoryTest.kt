/* What the Library reads, and how a refusal gets its own words (APPS-LIB-1). */
package tech.ghemotoc.android.library

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.library.LibraryContent
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.library.ShelfRefusal
import tech.ghemotoc.ui.library.StoryListSource

class LibraryRepositoryTest {
    private val database = FakeLibraryDatabase()
    private val repository = LibraryRepository(database)

    @Test
    fun `the tab brings lists, shelves, follows and reading days together`() = runBlocking {
        val answer = assertIs<DataResult.Success<LibraryContent>>(repository.library())
        val content = assertIs<LibraryContent.Member>(answer.value)
        assertEquals(2, content.overview.counts.reading)
        assertEquals(listOf("Night", "Sea"), content.shelves.map { it.name })
        // One writer, one genre and one tag.
        assertEquals(3, content.followed)
        assertNull(content.readingDays)
    }

    @Test
    fun `one part that fails fails the tab, so no shelf seems lost`() = runBlocking {
        database.failures["my_reading_lists"] = offline
        assertEquals(offline, repository.library())
    }

    @Test
    fun `reading days come with the last seven days and the reminder`() = runBlocking {
        database.answers["my_reading_habit"] = """{"target":20,"remindersOn":true,"reminderTime":"19:00",
            "daysThisWeek":3,"minutesToday":18,"lastSevenDays":[{"day":"2026-12-23","minutes":18}],"isUnder18":true}"""
        val content = assertIs<DataResult.Success<LibraryContent>>(repository.library()).value
        val days = assertIs<LibraryContent.Member>(content).readingDays
        assertEquals("19:00", days?.reminderTime)
        assertEquals(18, days?.lastSevenDays?.single()?.minutes)
    }

    @Test
    fun `a shelf that is gone or private is not found`() = runBlocking {
        database.isShelfThere = false
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository.shelf("night"))
    }

    @Test
    fun `only a member known to be 18 or over counts as an adult`() = runBlocking {
        assertTrue(repository.isAdult())
        listOf("16_to_17", "13_to_15", "unknown").forEach { band ->
            database.answers["age_band"] = "\"$band\""
            assertFalse(repository.isAdult(), band)
        }
        database.failures["age_band"] = offline
        assertFalse(repository.isAdult())
    }

    @Test
    fun `each refusal keeps its own reason, and no answer says it was not saved`() = runBlocking {
        database.failures["create_reading_list"] = refused("name_taken")
        assertEquals(ShelfRefusal.NameTaken, repository.createShelf("Night"))
        database.failures["create_reading_list"] = refused("a_reason_from_later")
        assertEquals(ShelfRefusal.NotSaved, repository.createShelf("Night"))
        database.failures["create_reading_list"] = offline
        assertEquals(ShelfRefusal.NotSaved, repository.createShelf("Night"))
        database.failures.clear()
        assertNull(repository.createShelf("Night"))
    }

    @Test
    fun `a change to a shelf that is gone was not saved, but deleting it again is fine`() = runBlocking {
        database.isShelfThere = false
        assertEquals(ShelfRefusal.NotSaved, repository.renameShelf("night", "Day"))
        assertNull(repository.deleteShelf("night"))
    }

    @Test
    fun `a page read again asks for as many stories as it showed, 60 at most`() = runBlocking {
        listOf(0 to null, 21 to null, 42 to "42", 84 to "60").forEach { (shown, asked) ->
            repository.stories(StoryListSource.Shelf, "night", atLeast = shown)
            assertEquals(asked, database.calls.last().text("page_size"))
        }
    }
}
