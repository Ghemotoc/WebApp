/* The word count in the editor's toolbar is the database's own (S1-E16-13; count_words() in SQL). */
package tech.ghemotoc.android.write

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.write.wordCount

class WordCountTest {
    @Test
    fun `marks, pictures and footnotes don't count as words`() {
        val picture = "![a red door](picture:00000000-0000-4000-9200-000000000001)"
        // count_words() answers 13 to the same text; the address of a link counts there too.
        val text = "It's **forty-one**, *no* [link](https://a.b/c) \n\n***\n\n$picture end[a note here](footnote:). 1.240 șoapte"
        assertEquals(13, wordCount(text))
    }

    @Test
    fun `an empty page has no words`() {
        assertEquals(0, wordCount(""))
        assertEquals(0, wordCount("\n\n***\n\n"))
    }
}
