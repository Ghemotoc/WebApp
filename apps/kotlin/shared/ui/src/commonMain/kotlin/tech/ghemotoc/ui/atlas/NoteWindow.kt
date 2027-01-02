/*
 * Changes a question, an idea, a to-do or a decision: its words, what came of it and its kind
 * (S1-E16-113; IdeaItem.tsx on the website).
 * Who calls it: NotesPage.
 * What it calls next: AtlasChangeRepository.changeNote().
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.StoryNote
import tech.ghemotoc.data.StoryNotes
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__ideas__add__empty
import tech.ghemotoc.ui.resources.atlas__ideas__add__kind
import tech.ghemotoc.ui.resources.atlas__ideas__body
import tech.ghemotoc.ui.resources.atlas__ideas__edit
import tech.ghemotoc.ui.resources.atlas__ideas__outcome
import tech.ghemotoc.ui.resources.atlas__ideas__outcomeHint
import tech.ghemotoc.ui.resources.atlas__ideas__tickFailed
import tech.ghemotoc.ui.resources.manageChapters__save

/** The longest note and the longest outcome (the database's limits). */
private const val LONGEST_BODY = 1000
private const val LONGEST_OUTCOME = 2000

/** The window. */
@Composable
internal fun NoteWindow(note: StoryNote, model: AtlasPageModel<StoryNotes>, onClosed: () -> Unit) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    var body by rememberSaveable { mutableStateOf(note.body) }
    var outcome by rememberSaveable { mutableStateOf(note.outcome) }
    var kind by rememberSaveable { mutableStateOf(note.kind) }
    var isMissing by rememberSaveable { mutableStateOf(false) }
    val focus = remember { FocusRequester() }
    val close = {
        model.failureSeen()
        onClosed()
    }
    val save: () -> Unit = {
        isMissing = body.isBlank()
        val changed = note.copy(body = body.trim(), outcome = outcome.trim(), kind = kind)
        when {
            isMissing -> focus.requestFocus()
            changed == note -> close()
            else -> model.save({ changes.changeNote(changed) }) { close() }
        }
    }
    WindowPage(
        stringResource(Res.string.atlas__ideas__edit),
        close,
        buttons = { MainButton(stringResource(Res.string.manageChapters__save), save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, Res.string.atlas__ideas__tickFailed),
    ) {
        TextField(
            stringResource(Res.string.atlas__ideas__body),
            body,
            onValueChange = {
                body = it.take(LONGEST_BODY)
                isMissing = false
            },
            fieldModifier = Modifier.focusRequester(focus),
            problem = if (isMissing) stringResource(Res.string.atlas__ideas__add__empty) else null,
            minLines = 2,
        )
        TextField(
            stringResource(Res.string.atlas__ideas__outcome),
            outcome,
            onValueChange = { outcome = it.take(LONGEST_OUTCOME) },
            hint = stringResource(Res.string.atlas__ideas__outcomeHint),
            minLines = 2,
        )
        val kinds = noteKinds.map { PickChoice(it, noteKindName(it).orEmpty()) }
        LastRow { PickRow(stringResource(Res.string.atlas__ideas__add__kind), kinds, kind) { kind = it } }
    }
}
