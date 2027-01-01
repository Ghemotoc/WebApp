/* Which typed words the kind-words question finds, as on the website (S1-E16-36). */
package tech.ghemotoc.android.posting

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.ui.posting.hasUnkindWords

class KindWordsTest {
    private val phrases = listOf("idiot", "shut up", "ești prost", "don't write")

    @Test
    fun `a phrase is found whatever its capitals, accents and spaces`() {
        assertTrue(hasUnkindWords("You IDIOT!", phrases))
        assertTrue(hasUnkindWords("just shut   up now", phrases))
        assertTrue(hasUnkindWords("Esti prost", phrases))
        assertTrue(hasUnkindWords("Don’t write any more", phrases))
    }

    @Test
    fun `a phrase inside a longer word is not found`() {
        assertFalse(hasUnkindWords("An idiotproof recipe", phrases))
        assertFalse(hasUnkindWords("A lovely chapter", phrases))
    }

    @Test
    fun `a whole word after a longer one is still found`() = assertTrue(hasUnkindWords("idiotproof, idiot", phrases))

    @Test
    fun `an empty list finds nothing`() = assertFalse(hasUnkindWords("idiot", listOf("", " ")))
}
