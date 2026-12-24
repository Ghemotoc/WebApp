/*
 * Adds an event to the timeline (S1-E16-28; board E29).
 * Who calls it: TimelinePage.
 * What it calls next: AtlasRepository.addEvent().
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.KeyboardType
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.StoryEvent
import tech.ghemotoc.data.Storyline
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__newEvent
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__description
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__displayDate
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__displayDateHint
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__failed
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__sortRequired
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__sortValue
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__sortValueHint
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__title
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__titleRequired

/** What the writer typed. */
private data class EventDraft(val title: String = "", val date: String = "", val sort: String = "", val description: String = "") {
    /** The number that places the event; a comma counts as the point Romanian writers type. */
    val sortValue: Double? get() = sort.trim().replace(',', '.').toDoubleOrNull()?.takeIf { it.isFinite() }
}

/** The window. */
@Composable
internal fun NewEventWindow(storySlug: String, model: AtlasPageModel<Storyline>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    var draft by remember { mutableStateOf(EventDraft()) }
    var isChecked by rememberSaveable { mutableStateOf(false) }
    val titleFocus = remember { FocusRequester() }
    val sortFocus = remember { FocusRequester() }
    val close = {
        model.failureSeen()
        onClose()
    }
    val save: () -> Unit = {
        isChecked = true
        val sortValue = draft.sortValue
        when {
            draft.title.isBlank() -> titleFocus.requestFocus()
            sortValue == null -> sortFocus.requestFocus()
            else -> {
                val event = StoryEvent(id = "", draft.title.trim(), draft.date.trim(), sortValue, draft.description.trim())
                model.save({ atlas.addEvent(storySlug, event) }) { close() }
            }
        }
    }
    WindowPage(
        stringResource(Res.string.appAtlas__newEvent),
        close,
        buttons = { MainButton(stringResource(Res.string.atlas__ideas__add__button), save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, Res.string.atlas__storyline__timeline__add__failed),
    ) {
        TitleField(draft.title, isChecked, titleFocus) { draft = draft.copy(title = it) }
        TextField(
            stringResource(Res.string.atlas__storyline__timeline__add__displayDate),
            draft.date,
            onValueChange = { draft = draft.copy(date = it.take(LONGEST_NAME)) },
            hint = stringResource(Res.string.atlas__storyline__timeline__add__displayDateHint),
        )
        SortField(draft, isChecked, sortFocus) { draft = draft.copy(sort = it) }
        TextField(
            stringResource(Res.string.atlas__storyline__timeline__add__description),
            draft.description,
            onValueChange = { draft = draft.copy(description = it) },
            minLines = 2,
        )
    }
}

@Composable
private fun TitleField(title: String, isChecked: Boolean, focus: FocusRequester, onWrite: (String) -> Unit) = TextField(
    stringResource(Res.string.atlas__storyline__timeline__add__title),
    title,
    onValueChange = { onWrite(it.take(LONGEST_TITLE)) },
    fieldModifier = Modifier.focusRequester(focus),
    problem = if (isChecked && title.isBlank()) stringResource(Res.string.atlas__storyline__timeline__add__titleRequired) else null,
)

/** The number that puts the event in its place; readers never see it. */
@Composable
private fun SortField(draft: EventDraft, isChecked: Boolean, focus: FocusRequester, onWrite: (String) -> Unit) = TextField(
    stringResource(Res.string.atlas__storyline__timeline__add__sortValue),
    draft.sort,
    onValueChange = onWrite,
    fieldModifier = Modifier.focusRequester(focus),
    typing = FieldTyping(KeyboardOptions(keyboardType = KeyboardType.Decimal)),
    hint = stringResource(Res.string.atlas__storyline__timeline__add__sortValueHint),
    problem = if (isChecked && draft.sortValue == null) stringResource(Res.string.atlas__storyline__timeline__add__sortRequired) else null,
)
