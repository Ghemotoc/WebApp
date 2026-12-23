/*
 * The format buttons above a post (S1-E16-24): the same cases as the website's
 * src/features/forums/lib/postFormatting.test.ts.
 */
package tech.ghemotoc.android.forums

import kotlin.test.Test
import kotlin.test.assertEquals
import tech.ghemotoc.ui.forums.PostFormat
import tech.ghemotoc.ui.forums.TextSelection
import tech.ghemotoc.ui.forums.withFormat

class PostFormatTest {
    private fun press(text: String, start: Int, end: Int, format: PostFormat, linkWords: String = "link text") =
        withFormat(TextSelection(text, start, end), format, linkWords)

    /** The text with the selection drawn as [ and ]. */
    private fun shown(selection: TextSelection): String = with(selection) {
        "${text.take(start)}[${text.substring(start, end)}]${text.drop(end)}"
    }

    @Test
    fun `bold wraps the selected words, and pressed again takes the marks off`() {
        val bold = press("a big idea", 2, 5, PostFormat.Bold)
        assertEquals("a **[big]** idea", shown(bold))
        assertEquals("a [big] idea", shown(withFormat(bold, PostFormat.Bold, "")))
    }

    @Test
    fun `with nothing selected, the cursor lands between the marks`() =
        assertEquals("Hi *[]*", shown(press("Hi ", 3, 3, PostFormat.Italic)))

    @Test
    fun `italic on a bold word adds italic instead of breaking the bold`() =
        assertEquals("***big***", press("**big**", 2, 5, PostFormat.Italic).text)

    @Test
    fun `a link uses the selected words and selects the address to type`() =
        assertEquals("see [here]([https://])", shown(press("see here", 4, 8, PostFormat.Link)))

    @Test
    fun `a link with nothing selected gets the words it is given`() =
        assertEquals("[text linkului](https://)", press("", 0, 0, PostFormat.Link, "text linkului").text)

    @Test
    fun `quote marks each selected line`() =
        assertEquals("> one\n> two\nthree", press("one\ntwo\nthree", 1, 6, PostFormat.Quote).text)

    @Test
    fun `list pressed on a list takes the marks off`() =
        assertEquals("one\ntwo", press("- one\n- two", 0, 11, PostFormat.List).text)

    @Test
    fun `list with only the cursor marks its own line and keeps the cursor on the words`() =
        assertEquals("first\n- se[]cond", shown(press("first\nsecond", 8, 8, PostFormat.List)))
}
