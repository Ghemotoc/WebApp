/*
 * The words a reader selected in the chapter (S1-E16-36; board B12). There is one run of words at a
 * time, inside one paragraph, stanza or speech, because a note belongs to one.
 * Who calls it: ReaderPage keeps it; ChoosablePart for a long press, SelectionDots for the two dots,
 * PassageBar for the buttons, WordsWindow for the list of a paragraph's words.
 * What it calls next: PassagePicker, which knows the words under a finger.
 */
package tech.ghemotoc.ui.passage

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.geometry.Offset
import tech.ghemotoc.ui.notes.ChosenWords

/** The selection; it starts with nothing selected. */
@Stable
class PassageChoice {
    private val pickers = mutableMapOf<Int, PassagePicker>()

    /** What stays selected while a finger moves the other end. */
    private var fixed = WordSpan(0, 0)

    /** The selected words, or null. */
    var passage: Passage? by mutableStateOf(null)
        private set

    /** True while a finger moves an end: the buttons wait until it stops. */
    var isMoving: Boolean by mutableStateOf(false)
        private set

    /** The part whose words are listed for somebody who can't press one on the page, or null (S1-E16-91). */
    var listed: Int? by mutableStateOf(null)
        private set

    /** Lists the words of the part at [index]. */
    fun listWords(index: Int) {
        clear()
        listed = index
    }

    /** The text of the listed part, or null while none is. */
    fun listedText(): String? = listed?.let { pickers[it]?.plain }

    /** The list was closed. */
    fun closeList() {
        listed = null
    }

    /** The picker of the part at [index]. It stays when the part scrolls out of sight and back. */
    fun pickerOf(index: Int, plain: String): PassagePicker =
        pickers[index]?.takeIf { it.plain == plain } ?: PassagePicker(plain).also { pickers[index] = it }

    /** Selects the word under a long press in the part at [index]. @return false when there is none. */
    fun pressed(index: Int, finger: Offset): Boolean {
        val word = pickers[index]?.wordAt(finger) ?: return false
        fixed = word
        passage = Passage(index, word)
        isMoving = true
        return true
    }

    /** A finger takes hold of a dot: the [isEnd] one or the first one. The other end stays. */
    fun grabbed(isEnd: Boolean) {
        val words = passage?.words ?: return
        fixed = if (isEnd) WordSpan(words.start, words.start) else WordSpan(words.end, words.end)
        isMoving = true
    }

    /** The words now run from what is fixed to the word under the [finger], in either direction. */
    fun movedTo(finger: Offset) {
        val current = passage ?: return
        val word = pickers[current.part]?.wordAt(finger) ?: return
        passage = current.copy(words = fixed.joinedWith(word))
    }

    /** The finger let go. */
    fun released() {
        isMoving = false
    }

    /** Nothing is selected any more. */
    fun clear() {
        passage = null
        isMoving = false
    }

    /** Where the selected words stand on the screen, or null. */
    fun place(): PassagePlace? = passage?.let { pickers[it.part]?.placeOf(it.words) }

    /** The selected words themselves, or null. */
    fun words(): ChosenWords? = passage?.let { chosen -> pickers[chosen.part]?.let { wordsAt(it.plain, chosen.words) } }
}
