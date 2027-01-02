/* What Browse, Classics and the lists ask the database (APPS-HUB-5; boards A04, A05 and X10). */
package tech.ghemotoc.android.browse

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.android.home.listJson
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.android.search.FakeListDatabase
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GenresRepository
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignUpConnection
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.browse.BrowseContent
import tech.ghemotoc.ui.browse.BrowseRepository
import tech.ghemotoc.ui.stories.CookbookChip
import tech.ghemotoc.ui.stories.EVERY_LANGUAGE
import tech.ghemotoc.ui.stories.StoryLength
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.stories.hasCookbookChips
import tech.ghemotoc.ui.stories.toggled

/** Answers with three of the genres. */
private class FakeGenres : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> {
        val genres = """[{"slug":"food_writing","name_en":"Food and drink","name_ro":"Gastronomie"},
            {"slug":"crafts_and_making","name_en":"Crafts and making","name_ro":"Lucru manual"},
            {"slug":"cookery","name_en":"Cookery","name_ro":"Bucătărie"}]"""
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), genres))
    }

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)
}

class BrowseRepositoryTest {
    private val database = FakeListDatabase { question ->
        when (question.about) {
            "my_reading_languages" -> """["sv","en"]"""
            "featured_stories_now" -> "[]"
            "cookbook_genre_counts" -> "{}"
            "popular_in_countries_with_members" -> """["RO","SE"]"""
            "my_onboarding" -> """{"country_code":"RO"}"""
            "rising_writers" -> "[]"
            "writers_to_follow_now" -> """{"source":"automatic","writers":[]}"""
            else -> listJson(*Array(5) { "${question.about}-${question["language"]}-$it" })
        }
    }
    private val lists = StoryListRepository(database, "ro")
    private val pages = browseFrom("SE")

    /** Browse for somebody whose connection is in [country]. */
    private fun browseFrom(country: String?): BrowseRepository {
        val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = false), database, connection = { SignUpConnection(country = country) })
        return BrowseRepository(database, lists, GenresRepository(FakeGenres()), backend.popularPlaces)
    }

    @Test
    fun `a member's own picks come first, a visitor has none`() = runBlocking<Unit> {
        val member = (pages.browse(isMember = true) as DataResult.Success).value
        val visitor = (pages.browse(isMember = false) as DataResult.Success).value
        val lists = listOf(StoryListKind.Popular, StoryListKind.Completed, StoryListKind.Classics, StoryListKind.Cookbooks)
        assertEquals(listOf(StoryListKind.Picked) + lists, member.shelves.map { it.request.kind })
        assertEquals(lists, visitor.shelves.map { it.request.kind })
    }

    @Test
    fun `a member with no picks yet has no empty shelf`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about == "picked") listJson() else before(it) }
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        assertEquals(StoryListKind.Popular, browse.shelves.first().request.kind)
    }

    @Test
    fun `a public shelf under five fills up with other languages, the reader's first`() = runBlocking<Unit> {
        val before = database.answer
        val few = listJson("a")
        database.answer = { if (it.about == "popular" && it["language"] != null) few else before(it) }
        val shelf = (pages.browse(isMember = true) as DataResult.Success).value.shelves.single { it.request.kind == StoryListKind.Popular }
        val asked = database.questions.filter { it.about == "popular" }
        assertEquals(listOf("sv,en", null), asked.map { it["language"] })
        assertEquals(listOf(null, "sv,en"), asked.map { it["languages_first"] })
        assertEquals(5, shelf.stories.size)
        // The whole list opens on what the shelf counts: every language.
        assertEquals(EVERY_LANGUAGE, shelf.request.language)
        lists.page(shelf.request, isMember = true, offset = 24)
        assertNull(database.questions.last()["language"])
    }

    @Test
    fun `a public shelf still under five doesn't show, a member's own picks do`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about in setOf("popular", "picked")) listJson("a") else before(it) }
        val kinds = (pages.browse(isMember = true) as DataResult.Success).value.shelves.map { it.request.kind }
        assertTrue(StoryListKind.Picked in kinds)
        assertFalse(StoryListKind.Popular in kinds)
        assertEquals(1, database.questions.count { it.about == "picked" })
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

    /** Popular as the database answers it: ranked by the country, or by everyone for one with too few read stories. */
    private fun popularRankedBy(vararg rankedCountries: String) {
        val before = database.answer
        database.answer = {
            val country = it["popular_in"]?.takeIf { code -> code in rankedCountries }
            val ranking = if (country == null) "null" else "\"$country\""
            if (it.about == "popular") before(it)?.replace("\"popular_in\":null", "\"popular_in\":$ranking") else before(it)
        }
    }

    private fun popularOf(browse: BrowseContent) = browse.shelves.single { it.request.kind == StoryListKind.Popular }

    @Test
    fun `popular starts on the member's own country, and for a visitor on the connection's`() = runBlocking<Unit> {
        popularRankedBy("RO", "SE")
        val member = (pages.browse(isMember = true) as DataResult.Success).value
        val visitor = (pages.browse(isMember = false) as DataResult.Success).value
        assertEquals(listOf("RO", "SE"), listOf(member, visitor).map { popularOf(it).request.key })
        assertEquals(listOf("RO", "SE"), member.popularCountries)
        // The country goes in its own place, never as the list's key.
        assertTrue(database.questions.filter { it.about == "popular" }.all { it["list_key"] == null })
    }

    @Test
    fun `a country without members starts on everywhere, with the choice there`() = runBlocking<Unit> {
        popularRankedBy("RO", "SE")
        val browse = (browseFrom("JP").browse(isMember = false) as DataResult.Success).value
        assertNull(popularOf(browse).request.key)
        assertEquals(listOf("RO", "SE"), browse.popularCountries)
    }

    @Test
    fun `a country with too few read stories shows everyone's order and no countries`() = runBlocking<Unit> {
        popularRankedBy("SE")
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        assertEquals(5, popularOf(browse).stories.size)
        assertTrue(browse.popularCountries.isEmpty())
    }

    @Test
    fun `another country changes only Popular`() = runBlocking<Unit> {
        popularRankedBy("RO", "SE")
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        val swedish = (pages.popularIn("SE", isMember = true) as DataResult.Success).value
        val changed = browse.withPopular(swedish)
        assertEquals("SE", popularOf(changed).rankedIn)
        assertEquals(browse.shelves.map { it.request.kind }, changed.shelves.map { it.request.kind })
        assertEquals(browse.shelves.filter { it.request.kind != StoryListKind.Popular }, changed.shelves.filter { it.request.kind != StoryListKind.Popular })
    }

    @Test
    fun `three rising writers and the ones to follow stand in the database's order, with Follow for a member`() = runBlocking<Unit> {
        val before = database.answer
        val writers = listOf("ana", "bo", "cy", "di").joinToString(",", "[", "]") { """{"handle":"$it","display_name":"$it","latest_story":null}""" }
        database.answer = {
            when (it.about) {
                "rising_writers" -> writers
                "writers_to_follow_now" -> """{"source":"picked","writers":[{"handle":"bo","display_name":"bo"}]}"""
                "writer_follow_state" -> """{"following":${it["wanted_handle"] == "bo"},"follower_count":2}"""
                else -> before(it)
            }
        }
        val member = (pages.browse(isMember = true) as DataResult.Success).value.writers
        assertEquals(listOf("ana" to false, "bo" to true, "cy" to false), member.rising.map { it.handle to it.isFollowing })
        assertEquals(listOf<Boolean?>(true), member.toFollow.map { it.isFollowing })
        val stopped = member.following("bo", isFollowing = false)
        assertEquals(listOf<Boolean?>(false, false), listOf(stopped.rising[1].isFollowing, stopped.toFollow.single().isFollowing))
        // A visitor sees the writers without a button, and nobody asks whom they follow.
        database.questions.clear()
        val visitor = (pages.browse(isMember = false) as DataResult.Success).value.writers
        assertTrue(visitor.rising.all { it.isFollowing == null })
        assertTrue(database.questions.none { it.name == "writer_follow_state" })
    }

    @Test
    fun `the page is whole without its writers and its countries`() = runBlocking<Unit> {
        val before = database.answer
        val extras = setOf("rising_writers", "writers_to_follow_now", "popular_in_countries_with_members")
        database.answer = { if (it.about in extras) null else before(it) }
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        assertTrue(browse.writers.rising.isEmpty() && browse.writers.toFollow.isEmpty() && browse.popularCountries.isEmpty())
        assertNull(popularOf(browse).request.key)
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
    fun `cookbooks show once five are out, with the genres that have any`() = runBlocking<Unit> {
        val before = database.answer
        val five = listJson("a", "b", "c", "d", "e")
        database.answer = {
            when (it.about) {
                "cookbooks" -> five
                "cookbook_genre_counts" -> """{"cookery":264,"crafts_and_making":0,"food_writing":48}"""
                else -> before(it)
            }
        }
        val browse = (pages.browse(isMember = true) as DataResult.Success).value
        assertEquals(StoryListKind.Cookbooks, browse.shelves.last().request.kind)
        assertEquals(listOf("cookery" to 264, "food_writing" to 48), browse.genres.map { it.genre.slug to it.books })
        // The rows promise what the shelf's own languages hold.
        assertEquals("sv,en", database.questions.last { it.name == "cookbook_genre_counts" }["language"])
    }

    @Test
    fun `under five cookbooks there is no shelf, and nobody counts the genres`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about == "cookbooks") listJson("a", "b") else before(it) }
        val browse = (pages.browse(isMember = false) as DataResult.Success).value
        assertTrue(browse.shelves.none { it.request.kind == StoryListKind.Cookbooks })
        assertTrue(browse.genres.isEmpty())
        assertTrue(database.questions.none { it.name == "cookbook_genre_counts" })
    }

    @Test
    fun `a genre lists its most read stories, and with chips on its cookbooks`() = runBlocking<Unit> {
        val cookery = StoryListRequest(StoryListKind.Genre, "cookery")
        val asked = { listOf("list_kind", "list_key", "genre_slug").map { database.questions.last()[it] } }
        lists.page(cookery, isMember = false)
        assertEquals(listOf("popular", null, "cookery"), asked())
        val quickRecipes = cookery.toggled(CookbookChip.Quick).toggled(CookbookChip.Recipes)
        lists.page(quickRecipes, isMember = false)
        assertEquals(listOf("cookbooks", "recipes,quick", "cookery"), asked())
        assertEquals(cookery, quickRecipes.withoutFilters())
        assertEquals(cookery, quickRecipes.toggled(CookbookChip.Quick).toggled(CookbookChip.Recipes))
    }

    @Test
    fun `only the genres people cook and make things from have the chips`() {
        assertTrue(StoryListRequest(StoryListKind.Genre, "cookery").hasCookbookChips)
        assertFalse(StoryListRequest(StoryListKind.Genre, "horror").hasCookbookChips)
        assertFalse(StoryListRequest(StoryListKind.Cookbooks).hasCookbookChips)
    }

    @Test
    fun `one list that doesn't come is a problem for the page, never a silent gap`() = runBlocking<Unit> {
        val before = database.answer
        database.answer = { if (it.about == "popular") null else before(it) }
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
