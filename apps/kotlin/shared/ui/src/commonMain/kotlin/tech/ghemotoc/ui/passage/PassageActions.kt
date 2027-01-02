/*
 * What a reader can do with words of a chapter (S1-E16-36; board B12): a note, a quote, a copy or a
 * link to them.
 * Who calls it: ReaderScreen ties them to the notes, the clipboard and the share menu; PassageBar
 * and ChoosablePart offer them.
 * What it calls next: whatever it was given.
 */
package tech.ghemotoc.ui.passage

import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.notes.LONGEST_CHOSEN_WORDS
import tech.ghemotoc.ui.words.WordLookUp

/**
 * The actions; one that is null isn't offered.
 *
 * @property note opens the notes of the part at an index, on these words or on the whole part. A
 *   visitor has no notes, as on the website.
 * @property quote draws a card with these words.
 * @property copy only for a classic: a writer's own words aren't copied (S1-E4-06).
 * @property share sends the link to the part at an index, where the writer allows it.
 * @property meaning looks up a single word, where the story's language has a word list (S1-E4-18b).
 */
class PassageActions(
    val note: ((index: Int, words: ChosenWords?) -> Unit)? = null,
    val quote: ((index: Int, words: ChosenWords) -> Unit)? = null,
    val copy: ((String) -> Unit)? = null,
    val share: ((index: Int) -> Unit)? = null,
    val meaning: WordLookUp? = null,
) {
    /** What is offered on a part: no note where notes aren't on. */
    fun whereNotes(areOn: Boolean): PassageActions = PassageActions(note.takeIf { areOn }, quote, copy, share, meaning)

    /** False for a part without a button. */
    val hasButtons: Boolean get() = note != null || quote != null || copy != null || share != null

    /** False when selecting words would lead nowhere. */
    val hasAny: Boolean get() = hasButtons || meaning != null
}

/** True when a note can be on these words. */
internal val ChosenWords.fitsANote: Boolean get() = text.length <= LONGEST_CHOSEN_WORDS
