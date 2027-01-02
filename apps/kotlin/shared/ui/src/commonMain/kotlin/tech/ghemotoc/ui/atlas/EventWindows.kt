/*
 * The windows of an event on the timeline: what it says, and the form that adds or changes one
 * (S1-E16-28 and S1-E16-113; board E29).
 * Who calls it: TimelinePage.
 * What it calls next: AtlasRepository.addEvent() and AtlasChangeRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.KeyboardType
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.PlanVisibility
import tech.ghemotoc.data.StoryEvent
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.MetaText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__newEvent
import tech.ghemotoc.ui.resources.atlas__ideas__add__button
import tech.ghemotoc.ui.resources.atlas__readers__item__heading
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__description
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__displayDate
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__displayDateHint
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__failed
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__sortRequired
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__sortValue
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__sortValueHint
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__title
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__add__titleRequired
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__delete
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__edit
import tech.ghemotoc.ui.resources.atlas__storyline__timeline__removed
import tech.ghemotoc.ui.resources.manageChapters__save

/** The longest description (the database's limit). */
private const val LONGEST_DESCRIPTION = 5000

/** What the writer typed. */
private data class EventDraft(val title: String = "", val date: String = "", val sort: String = "", val description: String = "") {
    /** The number that places the event; a comma counts as the point Romanian writers type. */
    val sortValue: Double? get() = sort.trim().replace(',', '.').toDoubleOrNull()?.takeIf { it.isFinite() }

    companion object {
        fun of(event: StoryEvent) = EventDraft(event.title, event.displayDate, sortWords(event.sortValue), event.description)

        /** Keeps what was typed while the phone turns. */
        val Saver = listSaver<EventDraft, String>(
            save = { listOf(it.title, it.date, it.sort, it.description) },
            restore = { (title, date, sort, description) -> EventDraft(title, date, sort, description) },
        )
    }
}

/** 2055.3 as it is, and 1961.0 as "1961". */
fun sortWords(sortValue: Double): String {
    val whole = sortValue.toLong()
    return if (whole.toDouble() == sortValue) whole.toString() else sortValue.toString()
}

/** One event in full: what readers see of it, and the ways to change and to delete it. */
@Composable
internal fun EventWindow(
    event: StoryEvent,
    visibility: PlanVisibility,
    storySlug: String,
    model: AtlasPageModel<TimelineContent>,
    onClosed: () -> Unit,
) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    var isEditing by rememberSaveable { mutableStateOf(false) }
    if (isEditing) {
        EventFormWindow(storySlug, event, model, onClose = { isEditing = false })
        return
    }
    val close = {
        model.failureSeen()
        onClosed()
    }
    val delete = {
        // The window closes first, so the line with Undo isn't behind it.
        close()
        model.saveWithUndo(
            Res.string.atlas__storyline__timeline__removed,
            change = { changes.deleteEvent(event.id) },
            putBack = { removed -> changes.restoreEvent(storySlug, removed) },
        )
    }
    WindowPage(
        event.title,
        close,
        buttons = {
            MainButton(stringResource(Res.string.atlas__storyline__timeline__edit), onClick = { isEditing = true })
            QuietButton(stringResource(Res.string.atlas__storyline__timeline__delete), delete)
        },
        problem = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed),
    ) {
        if (event.displayDate.isNotBlank()) MetaText(event.displayDate)
        if (event.description.isNotBlank()) WindowText(event.description)
        val heading = stringResource(Res.string.atlas__readers__item__heading)
        VisibilityRows(PlanItem(event.id, storySlug), visibility, hint = null, { model.save(it) }, heading)
    }
}

/** The fields of an event. @param event the one to change, or null for a new one. */
@Composable
internal fun EventFormWindow(storySlug: String, event: StoryEvent?, model: AtlasPageModel<TimelineContent>, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val saving by model.saving.collectAsStateWithLifecycle()
    var draft by rememberSaveable(stateSaver = EventDraft.Saver) { mutableStateOf(event?.let(EventDraft::of) ?: EventDraft()) }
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
                val typed = StoryEvent(event?.id.orEmpty(), draft.title.trim(), draft.date.trim(), sortValue, draft.description.trim())
                model.save({ if (event == null) backend.atlas.addEvent(storySlug, typed) else backend.atlasChanges.changeEvent(typed) }) { close() }
            }
        }
    }
    val button = stringResource(if (event == null) Res.string.atlas__ideas__add__button else Res.string.manageChapters__save)
    val failed = if (event == null) Res.string.atlas__storyline__timeline__add__failed else Res.string.atlas__readers__item__saveFailed
    WindowPage(
        event?.title ?: stringResource(Res.string.appAtlas__newEvent),
        close,
        buttons = { MainButton(button, save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, failed),
    ) {
        TitleField(draft.title, isChecked, titleFocus) { draft = draft.copy(title = it) }
        TextField(
            stringResource(Res.string.atlas__storyline__timeline__add__displayDate),
            draft.date,
            onValueChange = { draft = draft.copy(date = it.take(LONGEST_SHORT_NAME)) },
            hint = stringResource(Res.string.atlas__storyline__timeline__add__displayDateHint),
        )
        SortField(draft, isChecked, sortFocus) { draft = draft.copy(sort = it) }
        TextField(
            stringResource(Res.string.atlas__storyline__timeline__add__description),
            draft.description,
            onValueChange = { draft = draft.copy(description = it.take(LONGEST_DESCRIPTION)) },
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
