/*
 * The notes of the chapter on screen: their numbers, and the window with one paragraph's notes
 * (S1-E16-36).
 * Who calls it: ReaderScreen, once per chapter.
 * What it calls next: NoteCounter for the numbers; NotesWindow.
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
import tech.ghemotoc.ui.reader.NoteActions
import tech.ghemotoc.ui.reader.ReaderAddress
import tech.ghemotoc.ui.reader.ReaderContent
import tech.ghemotoc.ui.reader.ReaderText

/**
 * Reads the numbers, draws the window that is open and gives the page what it needs.
 *
 * @return null where nobody can leave a note: for a visitor, as on the website, and in a chapter
 *   drawn from other fields than its text.
 */
@Composable
internal fun readerNotes(content: ReaderContent.Chapter, text: ReaderText, counter: NoteCounter, address: ReaderAddress): NoteActions? {
    // Two plain numbers, because the iPhone keeps only plain values while it turns.
    var openIndex by rememberSaveable { mutableStateOf<Int?>(null) }
    var openLine by rememberSaveable { mutableStateOf<Int?>(null) }
    val counts by counter.notes.collectAsStateWithLifecycle()
    val body = content.answer.body.orEmpty()
    // A line over the text, such as "This chapter needs a newer app", would shift every number.
    val canNote = content.isMember && body.isNotEmpty() && text.parts.size == content.parts.size
    LaunchedEffect(counter, body, canNote) { if (canNote) counter.read(body) }
    if (!canNote) return null

    openIndex?.let { index ->
        val runs = text.notableRuns(index)
        val part = counts.at(index)
        if (runs != null && part != null) {
            val chapter = CommentedChapter(address.storySlug, address.chapterCode, CommentPlace.Paragraph(part.block))
            NotesWindow(
                OpenNotes(chapter, linesToChoose(runs, text.isPoem), text.isPoem, part.isAnswered, startWith = openLine),
                onClose = {
                    openIndex = null
                    counter.read(body)
                },
            )
        }
    }
    return NoteActions(counts) { index, line ->
        openIndex = index
        openLine = line
    }
}
