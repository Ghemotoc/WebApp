/* Choosing another country for Popular and following a writer on Browse (S1-E16-116). */
package tech.ghemotoc.android.browse

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import tech.ghemotoc.android.home.listJson
import tech.ghemotoc.android.pictures.FixedSession
import tech.ghemotoc.android.search.FakeListDatabase
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.browse.BrowseChanges
import tech.ghemotoc.ui.browse.BrowseNotice
import tech.ghemotoc.ui.browse.BrowseRepository
import tech.ghemotoc.ui.browse.SuggestedWriter
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRepository
import tech.ghemotoc.ui.stories.StoryShelfContent

class BrowseChangesTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val writer = """{"handle":"ana","display_name":"Ana"}"""
    private val database = FakeListDatabase { question ->
        when (question.about) {
            "my_reading_languages" -> """["en"]"""
            "featured_stories_now" -> "[]"
            "popular_in_countries_with_members" -> """["RO","SE"]"""
            "my_onboarding" -> """{"country_code":"RO"}"""
            "rising_writers" -> "[$writer]"
            "writers_to_follow_now" -> """{"source":"picked","writers":[$writer]}"""
            "writer_follow_state" -> """{"following":false,"follower_count":2}"""
            "cookbook_genre_counts" -> "{}"
            "follow_writer" -> """{"following":${question["should_follow"]},"follower_count":3}"""
            else -> {
                val country = question["popular_in"]
                val ranking = if (country == null) "null" else "\"$country\""
                listJson(*Array(5) { "${question.about}-$country-$it" }).replace("\"popular_in\":null", "\"popular_in\":$ranking")
            }
        }
    }
    private val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), database)
    private val browse = BrowseRepository(database, StoryListRepository(database, "en"), backend.genres, backend.popularPlaces)
    private val page = PageLoader(scope, backend.session.signInState, browse::browse)
    private val changes = BrowseChanges(scope, page, backend, browse, "en")

    @AfterTest
    fun stop() = scope.cancel()

    private val popular: StoryShelfContent get() = page.page!!.shelves.single { it.request.kind == StoryListKind.Popular }
    private val onPage: List<SuggestedWriter> get() = page.page!!.writers.run { rising + toFollow }

    @Test
    fun `another country brings its stories, and everywhere asks for none`() {
        assertEquals("RO", popular.request.key)
        changes.pickCountry("SE")
        assertEquals("SE", popular.request.key)
        assertEquals("popular-SE-0", popular.stories.first().slug)
        changes.pickCountry(null)
        assertNull(popular.request.key)
        assertNull(database.questions.last { it.about == "popular" }["popular_in"])
    }

    @Test
    fun `a picked country with too few read stories keeps the choice on the page`() {
        val before = database.answer
        database.answer = { if (it["popular_in"] == "SE") listJson("a", "b") else before(it) }
        changes.pickCountry("SE")
        assertEquals("SE", popular.request.key)
        assertEquals(2, popular.stories.size)
        assertEquals(listOf("RO", "SE"), page.page!!.popularCountries)
    }

    @Test
    fun `a country that can't be read leaves the covers and says so`() {
        val before = database.answer
        database.answer = { if (it.about == "popular") null else before(it) }
        changes.pickCountry("SE")
        assertEquals("RO", popular.request.key)
        assertEquals(BrowseNotice.NotLoaded, changes.notice.value)
        changes.noticeShown()
        assertNull(changes.notice.value)
    }

    @Test
    fun `a follow changes the writer in both parts`() {
        changes.follow("ana", true)
        assertEquals(listOf<Boolean?>(true, true), onPage.map { it.isFollowing })
        changes.follow("ana", false)
        assertEquals(listOf<Boolean?>(false, false), onPage.map { it.isFollowing })
    }

    @Test
    fun `a follow that isn't saved leaves the button and says so`() {
        database.answer = { null }
        changes.follow("ana", true)
        assertEquals(listOf<Boolean?>(false, false), onPage.map { it.isFollowing })
        assertEquals(BrowseNotice.FollowNotSaved, changes.notice.value)
    }
}
