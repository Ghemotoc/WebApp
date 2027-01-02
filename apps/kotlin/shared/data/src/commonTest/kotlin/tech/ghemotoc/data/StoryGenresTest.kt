/*
 * Tests the rules of the Genres and Moods fields (S1-E16-96).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.core.database.StoryRating

private fun genre(slug: String, name: String, minimum: StoryRating = StoryRating.ALL_AGES) =
    Genre(slug, name, name, minimumRating = minimum)

private val list = listOf(
    genre("epic_fantasy", "Epic fantasy"),
    genre("fantasy", "Fantasy"),
    genre("mystery", "Mystery"),
    genre("science_fiction", "Științifico-fantastic"),
    genre("erotica", "Erotica", StoryRating.V18_PLUS),
)

class StoryGenresTest {
    private fun offered(chosen: List<String>, typed: String, use: Map<String, Int> = emptyMap()) =
        genresToOffer(list, chosen, typed, "en", use).map { it.slug }

    @Test
    fun `the empty field offers the most used genres first and no chosen one`() {
        assertEquals(listOf("mystery", "epic_fantasy", "science_fiction", "erotica"), offered(listOf("fantasy"), "", mapOf("mystery" to 4)))
    }

    @Test
    fun `typing finds a genre without its accents, and a name that begins so comes first`() {
        assertEquals(listOf("fantasy", "epic_fantasy"), offered(emptyList(), "fanta").filter { "fantasy" in it })
        assertEquals("science_fiction", genreNamed(list, emptyList(), "stiintifico-fantastic", "en")?.slug)
        assertNull(genreNamed(list, listOf("fantasy"), "Fantasy", "en"))
    }

    @Test
    fun `three genres leave nothing to offer`() {
        assertEquals(emptyList(), offered(listOf("fantasy", "mystery", "erotica"), "e"))
    }

    @Test
    fun `an adult genre needs the adult rating, also before a rating is picked`() {
        assertTrue(needsAdultRating(list, listOf("erotica"), null))
        assertTrue(needsAdultRating(list, listOf("erotica"), StoryRating.V16_PLUS))
        assertFalse(needsAdultRating(list, listOf("erotica"), StoryRating.V18_PLUS))
        assertFalse(needsAdultRating(list, listOf("fantasy"), null))
    }

    @Test
    fun `a third mood stays off until one of the two is cleared`() {
        assertEquals(listOf("sad", "cosy"), toggledMood(listOf("sad", "cosy"), "scary"))
        assertEquals(listOf("cosy"), toggledMood(listOf("sad", "cosy"), "sad"))
        assertEquals(listOf("sad", "cosy"), toggledMood(listOf("sad"), "cosy"))
    }
}
