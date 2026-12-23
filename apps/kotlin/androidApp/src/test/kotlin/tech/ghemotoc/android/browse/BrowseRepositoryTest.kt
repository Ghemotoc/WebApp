/* What Browse, Classics and the lists ask the database (APPS-HUB-5; boards A04, A05 and X10). */
package tech.ghemotoc.android.browse

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.listJson
import tech.ghemotoc.android.search.FakeListDatabase
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.browse.BrowseRepository
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest

class BrowseRepositoryTest {
    private val database = FakeListDatabase { question ->
        when (question.about) {
            "my_reading_languages" -> """["sv","en"]"""
            else -> listJson("${question.about}-${question["language"]}")
        }
    }
    private val lists = StoryListRepository(database, "ro")
    private val pages = BrowseRepository(lists)

    @Test
    fun `a member sees picks, a visitor new and rising stories`() = runBlocking<Unit> {
        val member = assertIs<DataResult.Success<*>>(pages.browse(isMember = true)).value
        val visitor = assertIs<DataResult.Success<*>>(pages.browse(isMember = false)).value
        assertTrue(member.toString().contains("picked-sv,en"))
        assertTrue(visitor.toString().contains("rising-ro"))
    }

    @Test
    fun `a member with no picks yet gets rising stories`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about == "picked") listJson() else before(it) }
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        assertEquals(StoryListKind.Rising, browse.picks.request.kind)
    }

    @Test
    fun `one list that doesn't come is a problem for the page, never a silent gap`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about == "trending") null else before(it) }
        assertIs<DataResult.Failure>(pages.browse(isMember = false))
        database.answer = { if (it["language"] == "en") null else before(it) }
        assertIs<DataResult.Failure>(pages.classics(isMember = false))
    }

    @Test
    fun `classics have a shelf a language and one for the world, without empty ones`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it["language"] == "en") listJson() else before(it) }
        val classics = (pages.classics(isMember = true) as DataResult.Success).value
        assertEquals(listOf("ro", null), classics.shelves.map { it.request.language })
        // Classics never follow the reading languages, so nobody asks for them.
        assertTrue(database.questions.none { it.name == "my_reading_languages" })
    }

    @Test
    fun `a list asks for its own order, a whole page and the reader's languages`() = runBlocking<Unit> {
        lists.page(StoryListRequest(StoryListKind.Category, "poetry"), isMember = true, offset = 24)
        val asked = database.questions.last()
        assertEquals("poetry", asked["list_key"])
        assertEquals("popular", asked["sort_order"])
        assertEquals("24", asked["page_size"]?.removeSuffix(".0"))
        assertEquals("24", asked["page_offset"]?.removeSuffix(".0"))
        assertEquals("sv,en", asked["language"])
    }

    @Test
    fun `an English reader who picked no languages reads English, a Romanian both`() = runBlocking<Unit> {
        database.answer = { if (it.about == "my_reading_languages") "null" else listJson() }
        lists.page(StoryListRequest(StoryListKind.Trending), isMember = true)
        assertEquals("ro,en", database.questions.last()["language"])
        StoryListRepository(database, "en").page(StoryListRequest(StoryListKind.Trending), isMember = true)
        assertEquals("en", database.questions.last()["language"])
    }

    @Test
    fun `Everyone finds both ratings stored under that name, the others find their own`() = runBlocking<Unit> {
        lists.page(StoryListRequest(StoryListKind.Trending, rating = StoryRating.ALL_AGES), isMember = false)
        assertEquals("13_plus", database.questions.last()["highest_rating"])
        assertNull(database.questions.last()["story_rating"])
        lists.page(StoryListRequest(StoryListKind.Trending, rating = StoryRating.V16_PLUS), isMember = false)
        assertEquals("16_plus", database.questions.last()["story_rating"])
        assertNull(database.questions.last()["highest_rating"])
    }
}
