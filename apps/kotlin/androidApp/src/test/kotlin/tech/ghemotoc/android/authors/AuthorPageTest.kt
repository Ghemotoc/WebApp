/*
 * A classic writer's page in the apps (S1-E16-111), against a stand-in database, with an invented
 * writer. Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.authors

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.android.story.FakeStoryDatabase
import tech.ghemotoc.android.story.storyPageJson
import tech.ghemotoc.core.api.ClassicAuthorAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.authors.AuthorLoader
import tech.ghemotoc.ui.authors.AuthorRepository
import tech.ghemotoc.ui.authors.AuthorTexts
import tech.ghemotoc.ui.authors.AuthorYears
import tech.ghemotoc.ui.authors.YearsLabel
import tech.ghemotoc.ui.authors.authorText
import tech.ghemotoc.ui.authors.authorYears
import tech.ghemotoc.ui.authors.biographyLanguages
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.story.writerRoute

/** The page of an invented writer, as the database sends it. */
private const val PAGE = """{"id":"a-1","slug":"ana-vesper","name":"Ana Vesper","birth_year":1839,"died_year":1889,
    "pronoun":"she","texts":{"en":{"lede":"Poet of the marsh."}},"source_links":[],"portrait":null,
    "works_count":2,"kinds":[{"kind":"poem","count":1}],"languages":[{"code":"ro","count":2}],
    "best":{"id":"s-1","slug":"salt","title":"Salt","writer":{"handle":"classics","display_name":"Ana Vesper"},
    "blurb":"A winter by the sea."}}"""

class AuthorPageTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeStoryDatabase().apply {
        answers["classic_author_page"] = PAGE
        answers["browse_stories"] = """{"stories":[],"total":0}"""
    }

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = AuthorLoader(
        scope,
        MutableStateFlow(SignInState.SignedIn),
        AuthorRepository(database),
        slug = "ana-vesper",
    )

    private fun listKeys() = database.asked.filter { it.first == "browse_stories" }.map { it.second?.get("list_key") }

    @Test
    fun `the page arrives and then the writer's other works are asked for`() {
        val author = open()
        val page = (author.page.state.value as ScreenState.Ready).value
        assertEquals("A winter by the sea.", page.best.blurb)
        assertEquals(listOf(JsonPrimitive("a-1")), listKeys())
    }

    @Test
    fun `picking a kind lists that kind only and picking none lists every work`() {
        val author = open()
        author.showKind("poem")
        author.showKind(null)
        assertEquals(listOf("a-1", "a-1:poem", "a-1").map { JsonPrimitive(it) }, listKeys())
    }

    @Test
    fun `a writer with no page is not found and no works are asked for`() {
        database.answers["classic_author_page"] = "null"
        val author = open()
        assertEquals(ScreenState.Problem(DataProblem.NotFound), author.page.state.value)
        assertEquals(emptyList(), listKeys())
    }

    @Test
    fun `a moved address is followed only once`() {
        database.answers["classic_author_page"] = """{"moved_to":"ana-vesper"}"""
        open()
        assertEquals(2, database.askedNames.count { it == "classic_author_page" })
    }

    @Test
    fun `a tap on a classic's author opens the author page in the app`() {
        val story = DataJson.decodeFromString(StoryPageAnswer.serializer(), storyPageJson())
        val classic = story.copy(
            writer = story.writer.copy(classicAuthor = ClassicAuthorAnswer("Ana Vesper", slug = "ana-vesper")),
        )
        assertEquals(AppRoute.Author("ana-vesper"), writerRoute(classic))
        assertEquals(AppRoute.Writer(story.writer.handle), writerRoute(story))
    }

    @Test
    fun `the years say what is known`() {
        val beforeChrist = { year: Int -> "$year BC" }
        assertEquals(AuthorYears(YearsLabel.Lived, "1839–1889"), authorYears(1839, 1889, beforeChrist))
        assertEquals(AuthorYears(YearsLabel.Born, "700 BC"), authorYears(-700, null, beforeChrist))
        assertEquals(AuthorYears(YearsLabel.Died, "1889"), authorYears(null, 1889, beforeChrist))
        assertNull(authorYears(null, null, beforeChrist))
    }

    @Test
    fun `a text missing in the page's language shows in English and in no other`() {
        val texts = mapOf("en" to AuthorTexts(bio = "English"), "fr" to AuthorTexts(bio = "French", hook = "Accroche"))
        assertEquals("en", authorText(texts, "ro") { it.bio }?.language)
        assertNull(authorText(texts, "ro") { it.hook })
        assertEquals(listOf("en", "fr"), biographyLanguages(texts, "ro"))
        assertEquals(listOf("fr", "en"), biographyLanguages(texts, "fr"))
    }
}
