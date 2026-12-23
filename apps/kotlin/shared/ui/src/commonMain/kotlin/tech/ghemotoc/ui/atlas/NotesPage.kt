/*
 * Questions and ideas: what the writer wants to remember about the story (S1-E16-28; board E31).
 * Who calls it: AtlasScreen.
 * What it calls next: AtlasRepository.notes(), addNote() and tickNote().
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.StoryNote
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__openNotes
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__ideas__add__empty
import tech.ghemotoc.ui.resources.atlas__ideas__add__failed
import tech.ghemotoc.ui.resources.atlas__ideas__add__line
import tech.ghemotoc.ui.resources.atlas__ideas__doneHeading
import tech.ghemotoc.ui.resources.atlas__ideas__empty__done
import tech.ghemotoc.ui.resources.atlas__ideas__empty__open
import tech.ghemotoc.ui.resources.atlas__ideas__heading
import tech.ghemotoc.ui.resources.atlas__ideas__kinds__decision
import tech.ghemotoc.ui.resources.atlas__ideas__kinds__idea
import tech.ghemotoc.ui.resources.atlas__ideas__kinds__question
import tech.ghemotoc.ui.resources.atlas__ideas__kinds__todo
import tech.ghemotoc.ui.resources.atlas__ideas__tickFailed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

private const val QUESTION = "question"
private const val IDEA = "idea"

/** The kind of a new note: the page has one field, and a question ends with a question mark. */
fun kindOfNew(note: String): String = if (note.trimEnd().endsWith('?')) QUESTION else IDEA

/** The page. */
@Composable
internal fun NotesPage(storySlug: String, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "atlas-notes-$storySlug") { AtlasPageModel(backend) { backend.atlas.notes(storySlug) } }
    val saving by model.saving.collectAsStateWithLifecycle()
    var isShowingDone by rememberSaveable { mutableStateOf(false) }
    // Which of the two changes failed: a tick is told over the page, a new note under its field.
    var isTicking by rememberSaveable { mutableStateOf(false) }
    val title = stringResource(Res.string.atlas__ideas__heading)
    val tick = { note: StoryNote, isDone: Boolean ->
        isTicking = true
        model.save({ backend.atlas.tickNote(note.id, isDone) })
    }
    AtlasFrame(
        model,
        title,
        title,
        modifier,
        notice = failureWords(saving.failure, Res.string.atlas__ideas__tickFailed).takeIf { isTicking },
        foot = {
            val problem = failureWords(saving.failure, Res.string.atlas__ideas__add__failed).takeUnless { isTicking }
            NewNoteBar(saving, problem) { words, onSaved ->
                isTicking = false
                model.save({ backend.atlas.addNote(storySlug, kindOfNew(words), words) }) {
                    // The new note is open, so that is the list to look at.
                    isShowingDone = false
                    onSaved()
                }
            }
        },
    ) { notes ->
        val shown = notes.items.filter { (it.doneAt != null) == isShowingDone }
        PageList {
            item(key = "tabs") { PageSection { NoteTabs(isShowingDone) { isShowingDone = it } } }
            if (shown.isEmpty()) item(key = "none") { NoNotes(isShowingDone) }
            pageRows(shown, key = { it.id }) { note ->
                CheckRow(withoutLinkMarks(note.body), noteKindName(note.kind), isTicked = isShowingDone) { tick(note, it) }
            }
        }
    }
}

/** Open and Done. */
@Composable
private fun NoteTabs(isShowingDone: Boolean, onPick: (Boolean) -> Unit) {
    val names = listOf(stringResource(Res.string.appAtlas__openNotes), stringResource(Res.string.atlas__ideas__doneHeading))
    TabsRow(names, picked = if (isShowingDone) 1 else 0, onPick = { onPick(it == 1) })
}

@Composable
private fun NoNotes(isShowingDone: Boolean) = PageSection {
    WindowText(stringResource(if (isShowingDone) Res.string.atlas__ideas__empty__done else Res.string.atlas__ideas__empty__open))
}

/** "Question"; null for a kind this version doesn't know. */
@Composable
private fun noteKindName(kind: String): String? = when (kind) {
    QUESTION -> stringResource(Res.string.atlas__ideas__kinds__question)
    IDEA -> stringResource(Res.string.atlas__ideas__kinds__idea)
    "todo" -> stringResource(Res.string.atlas__ideas__kinds__todo)
    "decision" -> stringResource(Res.string.atlas__ideas__kinds__decision)
    else -> null
}

/** The field at the foot. @param onAdd saves the words; its second part runs once they are saved. */
@Composable
private fun NewNoteBar(saving: AtlasSaving, problem: String?, onAdd: (String, () -> Unit) -> Unit) {
    var words by rememberSaveable { mutableStateOf("") }
    var isMissing by rememberSaveable { mutableStateOf(false) }
    val label = stringResource(Res.string.atlas__ideas__add__line)
    val send = {
        isMissing = words.isBlank()
        if (!isMissing) onAdd(words.trim()) { words = "" }
    }
    BottomBar {
        Column(Modifier.widthIn(max = GhemotocSize.columnMax), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
            val shown = if (isMissing) stringResource(Res.string.atlas__ideas__add__empty) else problem
            FieldBox(
                words,
                onValueChange = {
                    words = it
                    isMissing = false
                },
                spokenName = label,
                problem = shown,
                placeholder = label,
                trailing = { IconButton(GhemotocIcons.Send, stringResource(Res.string.atlas__ideas__add__button), send) },
                isLocked = saving.isBusy,
            )
            if (shown != null) ProblemLine(shown)
        }
    }
}
