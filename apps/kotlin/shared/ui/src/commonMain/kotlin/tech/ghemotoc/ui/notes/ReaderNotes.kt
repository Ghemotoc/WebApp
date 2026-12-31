/*
 * The notes of the chapter on screen: their numbers, and the paragraph whose notes are open
 * (S1-E16-36).
 * Who calls it: ReaderScreen, once per chapter.
 * What it calls next: NoteCounter for the numbers. ReaderScreen draws the open notes with NotesWindow.
 */
package tech.ghemotoc.ui.notes

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import tech.ghemotoc.ui.comments.CommentPlace
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.passage.WordSpan
import tech.ghemotoc.ui.passage.wordsAt
import tech.ghemotoc.ui.reader.NoteActions
import tech.ghemotoc.ui.reader.ReaderAddress
import tech.ghemotoc.ui.reader.ReaderContent
import tech.ghemotoc.ui.reader.ReaderText

/**
 * The notes of the chapter on screen.
 *
 * @property actions what the page needs, or null where nobody can leave a note: for a visitor, as on
 *   the website, and in a chapter drawn from other fields than its text.
 * @property open the paragraph whose notes are open, or null.
 * @property close closes them.
 */
class ReaderNotes(val actions: NoteActions?, val open: OpenNotes?, val close: () -> Unit)

/**
 * Reads the numbers and keeps which paragraph is open.
 *
 * @param isBesidePage the notes open in a panel, not in a window.
 */
@Composable
internal fun readerNotes(
    content: ReaderContent.Chapter,
    text: ReaderText,
    counter: NoteCounter,
    address: ReaderAddress,
    isBesidePage: Boolean,
): ReaderNotes {
    // Plain numbers, because the iPhone keeps only plain values while it turns.
    var openIndex by rememberSaveable { mutableStateOf<Int?>(null) }
    var openFrom by rememberSaveable { mutableStateOf<Int?>(null) }
    var openTo by rememberSaveable { mutableStateOf<Int?>(null) }
    val counts by counter.notes.collectAsStateWithLifecycle()
    val body = content.answer.body.orEmpty()
    // A line over the text, such as "This chapter needs a newer app", would shift every number.
    val canNote = content.isMember && body.isNotEmpty() && text.parts.size == content.parts.size
    LaunchedEffect(counter, body, canNote) { if (canNote) counter.read(body) }
    val close = {
        openIndex = null
        counter.read(body)
    }
    if (!canNote) return ReaderNotes(actions = null, open = null, close)

    val open = openIndex?.let { index ->
        val part = counts.at(index)
        val runs = text.notableRuns(index)
        if (part == null || runs == null) return@let null
        OpenNotes(
            CommentedChapter(address.storySlug, address.chapterCode, CommentPlace.Paragraph(part.block)),
            linesToChoose(runs, text.isPoem),
            text.isPoem,
            part.isAnswered,
            startWith = selectedWords(text.plainWords(index), openFrom, openTo),
            isBesidePage,
        )
    }
    val actions = NoteActions(counts) { index, words ->
        openIndex = index
        openFrom = words?.start
        openTo = words?.end
    }
    return ReaderNotes(actions, open, close)
}

/** The words between two places of [plain], or null when none were selected or the text is now shorter. */
private fun selectedWords(plain: String?, from: Int?, to: Int?): ChosenWords? =
    if (plain == null || from == null || to == null || to > plain.length) null else wordsAt(plain, WordSpan(from, to))
