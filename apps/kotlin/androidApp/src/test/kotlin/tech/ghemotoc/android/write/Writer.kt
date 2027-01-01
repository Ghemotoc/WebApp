/*
 * A writer at the keyboard, for the tests of the chapter editor (S1-E16-13, S1-E16-43).
 * Who uses it: the tests in this folder; what would be saved is in [Writer.saved].
 */
package tech.ghemotoc.android.write

import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.ui.write.ChapterEditorState
import tech.ghemotoc.ui.write.WritingLayout

/** A writer at the keyboard. */
internal class Writer(body: String = "", layout: WritingLayout = WritingLayout.Prose, title: String = "") {
    var saved: ChapterWords? = null
    val page = ChapterEditorState(ChapterWords(title, body), layout) { saved = it }
    val text: String get() = page.active.value.text

    fun put(start: Int, end: Int = start) = page.type(page.active, page.active.value.copy(selection = TextRange(start, end)))

    /** Types one key at a time, over the selection. */
    fun type(words: String) = words.forEach { insert(it.toString()) }

    /** Puts [words] in at once, as pasting does. */
    fun insert(words: String) {
        val now = page.active.value
        val new = now.text.replaceRange(now.selection.min, now.selection.max, words)
        page.type(page.active, TextFieldValue(new, TextRange(now.selection.min + words.length)))
    }

    fun backspace() {
        val now = page.active.value
        val start = if (now.selection.collapsed) now.selection.min - 1 else now.selection.min
        page.type(page.active, TextFieldValue(now.text.removeRange(start, now.selection.max), TextRange(start)))
    }

    /** Puts the cursor before [words]. */
    fun putBefore(words: String) = put(text.indexOf(words))

    /** Puts the cursor after [words]. */
    fun putAfter(words: String) = put(text.indexOf(words) + words.length)

    /** Selects [words]. */
    fun select(words: String) = text.indexOf(words).let { put(it, it + words.length) }
}
