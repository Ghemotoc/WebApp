/* What Search asks and shows (APPS-HUB-5; boards A07, A08, X09 and X41). */
package tech.ghemotoc.android.search

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.android.home.listJson
import tech.ghemotoc.core.database.CompletionStatus
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MoodsRepository
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.search.RecentSearches
import tech.ghemotoc.ui.search.SearchLoader
import tech.ghemotoc.ui.search.SearchRepository
import tech.ghemotoc.ui.search.SearchTab
import tech.ghemotoc.ui.search.Searched
import tech.ghemotoc.ui.search.searchIn
import tech.ghemotoc.ui.stories.FilterChoicesLoader
import tech.ghemotoc.ui.stories.StoryListRepository

private const val WRITERS = """{"total":1,"writers":[{"handle":"saltminer","display_name":"saltminer","bio":null,"story_count":3}]}"""

private const val TOGETHER = """{"total":2,"results":[
    {"kind":"thread","thread_number":31,"thread_title":"Salt mines","post_number":1},
    {"kind":"post","thread_number":31,"thread_title":"Salt mines","post_number":1,"snippet":"salt"}
]}"""

private const val MOODS = """[
    {"slug":"scary","name_en":"Scary","name_ro":"Înfricoșător","position":3},
    {"slug":"sad","name_en":"Sad","name_ro":"Trist","position":2,"names":{"sv":"Sorglig"}}
]"""

/** The moods table, or a lost connection. */
private class FakeMoods : TableReads {
    var isOffline = false
    var timesAsked = 0

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> {
        timesAsked++
        if (isOffline) return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), MOODS))
    }
}

class SearchLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedOut)
    private val database = FakeListDatabase { question ->
        when (question.about) {
            "search_writers" -> WRITERS
            "search_forum_posts" -> TOGETHER
            "search_spaces" -> """{"spaces":[],"total":0}"""
            "search_suggestion" -> "\"salt mine\""
            else -> if (question["list_key"] == "slat mine") listJson() else listJson("salt", "wind")
        }
    }
    private val moods = FakeMoods()

    /** Its own stand-in, so that the questions above are only the search's. */
    private val choicesDatabase = FakeListDatabase { """["en","ro"]""" }
    private val loader = SearchLoader(
        scope,
        signIn,
        StoryListRepository(database, "en"),
        SearchRepository(database, "en"),
        FilterChoicesLoader(scope, MoodsRepository(moods), choicesDatabase),
        RecentSearches(FakeNotes()),
    )

    private fun shownSlugs(): List<String> =
        (loader.foundStories.state.value as ScreenState.Ready).value.items.map { it.slug }

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `nothing is asked before a search`() {
        assertNull(loader.searched.value)
        assertEquals(0, database.questions.size)
    }

    @Test
    fun `a search finds stories, best match first, in every language`() {
        assertTrue(loader.submit("  salt "))
        assertEquals(listOf("salt", "wind"), shownSlugs())
        val asked = database.questions.single()
        val sent = listOf("list_kind", "list_key", "sort_order", "language").map { asked[it] }
        assertEquals(listOf("search", "salt", "relevance", null), sent)
        assertEquals(listOf("salt"), loader.recent.terms.value)
    }

    @Test
    fun `a single letter searches for nothing and is not kept`() {
        listOf("", " ", "a", " # ", "#a").forEach { assertFalse(loader.submit(it), it) }
        assertNull(loader.searched.value)
        assertEquals(emptyList(), loader.recent.terms.value)
        assertEquals(0, database.questions.size)
    }

    @Test
    fun `a word after the sign is a tag, and is kept with its sign`() {
        assertEquals(Searched("set in romania", isTag = true), searchIn(" #set in romania"))
        loader.submit("#set in romania")
        assertEquals("tag", database.questions.single()["list_kind"])
        assertEquals(listOf("#set in romania"), loader.recent.terms.value)
    }

    @Test
    fun `writers are looked for only when their tab opens, and once`() {
        loader.submit("salt")
        assertFalse(database.questions.any { it.name == "search_writers" })
        loader.openTab(SearchTab.Writers)
        loader.openTab(SearchTab.Stories)
        loader.openTab(SearchTab.Writers)
        assertEquals(1, database.questions.count { it.name == "search_writers" })
        assertEquals("saltminer", (loader.foundWriters.state.value as ScreenState.Ready).value.items.single().handle)
    }

    @Test
    fun `threads, posts and spaces are looked for when their tab opens, once a search`() {
        loader.submit("salt")
        listOf(SearchTab.Together, SearchTab.Spaces, SearchTab.Together).forEach(loader::openTab)
        val asked = database.questions.map { it.name }.filter { it == "search_forum_posts" || it == "search_spaces" }
        assertEquals(listOf("search_forum_posts", "search_spaces"), asked)
        val found = (loader.foundTogether.state.value as ScreenState.Ready).value.items
        assertEquals(listOf(true, false), found.map { it.isThread }, "A thread and its first post are two results")
        loader.submit("wind")
        assertEquals(ScreenState.Loading, loader.foundTogether.state.value)
    }

    @Test
    fun `Try again asks for the open tab only`() {
        loader.submit("salt")
        val before = database.answer
        database.answer = { null }
        loader.openTab(SearchTab.Spaces)
        assertEquals(ScreenState.Problem(DataProblem.Offline), loader.foundSpaces.state.value)
        database.answer = before
        loader.tryAgain()
        assertEquals("search_spaces", database.questions.last().name)
        assertEquals(0, (loader.foundSpaces.state.value as ScreenState.Ready).value.total)
    }

    @Test
    fun `a new search starts on the Stories tab without the last one's writers`() {
        loader.submit("salt")
        loader.openTab(SearchTab.Writers)
        loader.submit("wind")
        assertEquals(SearchTab.Stories, loader.tab.value)
        assertEquals(ScreenState.Loading, loader.foundWriters.state.value)
    }

    @Test
    fun `a search that finds nothing offers closer words`() {
        loader.submit("slat mine")
        assertEquals("salt mine", loader.suggestion.value)
        loader.submit("salt mine")
        assertNull(loader.suggestion.value)
    }

    @Test
    fun `no closer words, or no answer, leaves the hint out`() {
        val before = database.answer
        listOf("null", null).forEach { suggestion ->
            database.answer = { if (it.about == "search_suggestion") suggestion else before(it) }
            loader.clear()
            loader.submit("slat mine")
            assertNull(loader.suggestion.value)
        }
    }

    @Test
    fun `filters that leave nothing don't ask for closer words`() {
        loader.submit("salt")
        database.answer = { listJson() }
        val request = loader.foundStories.request.value!!
        loader.foundStories.show(request.copy(completion = CompletionStatus.COMPLETED))
        assertEquals("completed", database.questions.last()["completion"])
        assertFalse(database.questions.any { it.name == "search_suggestion" })
    }

    @Test
    fun `the languages stories are written in are read with the moods, once`() {
        loader.submit("salt")
        loader.submit("wind")
        assertEquals(listOf("en", "ro"), loader.filterChoices.value.languages)
        assertEquals("story_languages_written_in", choicesDatabase.questions.single().name)
    }

    @Test
    fun `the moods are read once, in their order, with a name in each language`() {
        assertEquals(0, moods.timesAsked)
        loader.submit("salt")
        loader.submit("wind")
        assertEquals(1, moods.timesAsked)
        assertEquals(listOf("sad", "scary"), loader.filterChoices.value.moods.map { it.slug })
        assertEquals(listOf("Trist", "Sad", "Sorglig", "Sad"), listOf("ro", "en", "sv", "nb").map { loader.filterChoices.value.moods.first().nameIn(it) })
    }

    @Test
    fun `stories are found without the moods, which the next search asks for again`() {
        moods.isOffline = true
        loader.submit("salt")
        assertEquals(listOf("salt", "wind"), shownSlugs())
        assertEquals(emptyList(), loader.filterChoices.value.moods)
        moods.isOffline = false
        loader.submit("wind")
        assertEquals(2, loader.filterChoices.value.moods.size)
    }

    @Test
    fun `a mood narrows the results, and Clear filters takes it off`() {
        loader.submit("salt")
        val request = loader.foundStories.request.value!!.copy(mood = "sad")
        loader.foundStories.show(request)
        assertEquals("sad", database.questions.last()["mood_slug"])
        assertTrue(request.isFiltered)
        assertNull(request.withoutFilters().mood)
    }

    @Test
    fun `the same search after a lost connection tries again`() {
        val before = database.answer
        database.answer = { null }
        loader.submit("salt")
        assertEquals(ScreenState.Problem(DataProblem.Offline), loader.foundStories.state.value)
        database.answer = before
        loader.submit("salt")
        assertEquals(listOf("salt", "wind"), shownSlugs())
    }

    @Test
    fun `emptying the field brings the first page back`() {
        loader.submit("salt")
        loader.clear()
        assertNull(loader.searched.value)
        assertEquals(ScreenState.Loading, loader.foundStories.state.value)
    }
}
