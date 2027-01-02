/* What Search asks and shows (APPS-HUB-5; boards A07, A08, X09 and X41; S1-E16-112). */
package tech.ghemotoc.android.search

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Duration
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
            "search_tags" -> """{"total":1,"tags":[{"name":"salt","story_count":2}]}"""
            "trending_tags" -> """["set in romania","choir"]"""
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
        typingPause = Duration.ZERO,
    )

    /** The questions a search sends; the popular tags are asked for on opening. */
    private fun searchQuestions() = database.questions.filterNot { it.name == "trending_tags" }

    private fun shownSlugs(): List<String> =
        (loader.foundStories.state.value as ScreenState.Ready).value.items.map { it.slug }

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `only the popular tags are asked for before a search`() {
        assertNull(loader.searched.value)
        assertEquals(listOf("trending_tags"), database.questions.map { it.name })
        assertEquals(listOf("set in romania", "choir"), loader.trendingTags.value)
    }

    @Test
    fun `typing asks for matching tags and nothing else, until a search starts`() {
        loader.whileTyping("#sal")
        assertEquals(listOf("salt"), loader.typedTags.value.map { it.name })
        assertEquals(listOf("search_tags"), searchQuestions().map { it.name })
        assertEquals("sal", searchQuestions().single()["term"])
        loader.submit("salt")
        assertTrue(loader.typedTags.value.isEmpty())
    }

    @Test
    fun `one letter asks for no tags`() {
        loader.whileTyping("sal")
        loader.whileTyping("s")
        assertTrue(loader.typedTags.value.isEmpty())
        assertEquals(1, searchQuestions().size)
    }

    @Test
    fun `a search finds stories, best match first, in every language`() {
        assertTrue(loader.submit("  salt "))
        assertEquals(listOf("salt", "wind"), shownSlugs())
        val asked = database.questions.single { it.name == "browse_stories" }
        val sent = listOf("list_kind", "list_key", "sort_order", "language").map { asked[it] }
        assertEquals(listOf("search", "salt", "relevance", null), sent)
        assertEquals(listOf("salt"), loader.recent.terms.value)
    }

    @Test
    fun `a single letter searches for nothing and is not kept`() {
        listOf("", " ", "a", " # ", "#a").forEach { assertFalse(loader.submit(it), it) }
        assertNull(loader.searched.value)
        assertEquals(emptyList(), loader.recent.terms.value)
        assertEquals(0, searchQuestions().size)
    }

    @Test
    fun `a word after the sign is a tag, and is kept with its sign`() {
        assertEquals(Searched("set in romania", isTag = true), searchIn(" #set in romania"))
        loader.submit("#set in romania")
        assertEquals("tag", searchQuestions().single()["list_kind"])
        assertEquals(listOf("#set in romania"), loader.recent.terms.value)
    }

    @Test
    fun `every tab is looked for with the search, once, so each can say how many it found`() {
        loader.submit("salt")
        listOf(SearchTab.Writers, SearchTab.Together, SearchTab.Spaces, SearchTab.Writers).forEach(loader::openTab)
        listOf("search_writers", "search_forum_posts", "search_spaces").forEach { name ->
            assertEquals(1, database.questions.count { it.name == name }, name)
        }
        assertEquals("saltminer", (loader.foundWriters.state.value as ScreenState.Ready).value.items.single().handle)
        val found = (loader.foundTogether.state.value as ScreenState.Ready).value.items
        assertEquals(listOf(true, false), found.map { it.isThread }, "A thread and its first post are two results")
    }

    @Test
    fun `Try again asks for the open tab only`() {
        val before = database.answer
        database.answer = { if (it.about == "search_spaces") null else before(it) }
        loader.submit("wind")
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
        val asked = database.questions.last { it.name == "search_writers" }
        assertEquals("wind", asked["term"])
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
