/* What Browse, Classics and the lists ask the database (APPS-HUB-5; boards A04, A05 and X10). */
package tech.ghemotoc.android.browse

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.listJson
import tech.ghemotoc.android.search.FakeListDatabase
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.browse.BrowseRepository
import tech.ghemotoc.ui.stories.StoryLength
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest

class BrowseRepositoryTest {
    private val database = FakeListDatabase { question ->
        when (question.about) {
            "my_reading_languages" -> """["sv","en"]"""
            "featured_stories_now" -> "[]"
            else -> listJson("${question.about}-${question["language"]}")
        }
    }
    private val lists = StoryListRepository(database, "ro")
    private val pages = BrowseRepository(database, lists)

    @Test
    fun `a member's own picks come first, a visitor has none`() = runBlocking<Unit> {
        val member = (pages.browse(isMember = true) as DataResult.Success).value
        val visitor = (pages.browse(isMember = false) as DataResult.Success).value
        val lists = listOf(StoryListKind.Trending, StoryListKind.Completed, StoryListKind.Classics)
        assertEquals(listOf(StoryListKind.Picked) + lists, member.shelves.map { it.request.kind })
        assertEquals(lists, visitor.shelves.map { it.request.kind })
    }

    @Test
    fun `a member with no picks yet has no empty shelf`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about == "picked") listJson() else before(it) }
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        assertEquals(StoryListKind.Trending, browse.shelves.first().request.kind)
    }

    @Test
    fun `the first featured story stands on top, and the page is whole without one`() = runBlocking<Unit> {
        val before = database.answer
        val card = """{"id":"1","slug":"ward","title":"Ward Nine","writer":{"handle":"saltminer","display_name":"saltminer"}}"""
        database.answer = { if (it.about == "featured_stories_now") "[$card]" else before(it) }
        assertEquals("ward", (pages.browse(isMember = false) as DataResult.Success).value.featured?.slug)
        database.answer = { if (it.about == "featured_stories_now") null else before(it) }
        assertNull((pages.browse(isMember = false) as DataResult.Success).value.featured)
    }

    @Test
    fun `a search can keep to one language and length, and Clear filters takes both off`() = runBlocking<Unit> {
        val all = StoryListRequest(StoryListKind.Search, "salt")
        val narrowed = all.copy(language = "ro", length = StoryLength.Short)
        lists.page(narrowed, isMember = false)
        assertEquals(listOf("ro", "short"), listOf("language", "story_length").map { database.questions.last()[it] })
        assertTrue(narrowed.isFiltered)
        assertEquals(all, narrowed.withoutFilters())
    }

    @Test
    fun `the language of a shelf of classics is the list's own and no filter`() {
        val romanian = StoryListRequest(StoryListKind.Classics, language = "ro")
        assertFalse(romanian.isFiltered)
        assertEquals(romanian, romanian.withoutFilters())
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
        assertEquals("newest", database.questions.single { it["page_size"]?.removeSuffix(".0") == "3" }["sort_order"])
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
