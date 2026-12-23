/* The initials, the website's short form and the public bookshelves (APPS-HUB-6). */
package tech.ghemotoc.android.writer

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.writer.PublicShelfAnswer
import tech.ghemotoc.ui.writer.WriterRepository
import tech.ghemotoc.ui.writer.initialsOf
import tech.ghemotoc.ui.writer.websiteHost

class WriterRulesTest {
    private val database = FakeWriterDatabase()
    private val repository = WriterRepository(database, "en")

    @Test
    fun `initials are the first letters of two words`() {
        assertEquals("IW", initialsOf("ink wolf the third"))
        assertEquals("I", initialsOf("inkwolf"))
        assertEquals("ȘT", initialsOf("  ștefan   țepeș ").replace('Ț', 'T'))
        assertEquals("", initialsOf(" "))
    }

    @Test
    fun `a website shows without its scheme and opens only as a web page`() {
        assertEquals("inkwolf.ro/books", websiteHost("https://www.inkwolf.ro/books/?a=1#top"))
        assertEquals("inkwolf.ro", websiteHost("http://inkwolf.ro/"))
        assertNull(websiteHost("javascript:alert(1)"))
        assertNull(websiteHost("https://"))
        assertNull(websiteHost(null))
    }

    @Test
    fun `public bookshelves come with their owner and their covers`() = runBlocking<Unit> {
        database.answers["profile_bookshelves"] =
            """[{"id":"s-1","name":"Mines","is_public":true,"is_own":false,"owner":{"handle":"inkwolf","pen_name":null},
               "story_count":1,"covers":[{"id":"1","slug":"ward-nine","title":"Ward Nine",
               "writer":{"handle":"saltminer","display_name":"saltminer"}}]}]"""
        val shelves = assertIs<DataResult.Success<List<PublicShelfAnswer>>>(repository.shelves("inkwolf")).value
        assertEquals("@inkwolf", shelves.single().owner?.shownName)
        assertEquals("ward-nine", shelves.single().covers.single().slug)
    }

    @Test
    fun `the bookshelves of a hidden profile aren't there`() = runBlocking<Unit> {
        database.answers["profile_bookshelves"] = "null"
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository.shelves("inkwolf"))
    }
}
