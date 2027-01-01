/*
 * The windows of the Marketing page: one ready-made note, and a note of the writer's own
 * (S1-E16-41; the website's MarketingFields.tsx and MarketingDetailItem.tsx).
 * Who calls it: MarketingPage.
 * What it calls next: MarketingRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MarketingDetail
import tech.ghemotoc.data.MarketingNotes
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__entry__body
import tech.ghemotoc.ui.resources.atlas__marketing__details__add
import tech.ghemotoc.ui.resources.atlas__marketing__details__addFailed
import tech.ghemotoc.ui.resources.atlas__marketing__details__addSubmit
import tech.ghemotoc.ui.resources.atlas__marketing__details__delete
import tech.ghemotoc.ui.resources.atlas__marketing__details__deleteFailed
import tech.ghemotoc.ui.resources.atlas__marketing__details__deleteQuestion
import tech.ghemotoc.ui.resources.atlas__marketing__details__edit
import tech.ghemotoc.ui.resources.atlas__marketing__details__keep
import tech.ghemotoc.ui.resources.atlas__marketing__details__name
import tech.ghemotoc.ui.resources.atlas__marketing__details__nameHint
import tech.ghemotoc.ui.resources.atlas__marketing__details__nameRequired
import tech.ghemotoc.ui.resources.atlas__marketing__details__nameTaken
import tech.ghemotoc.ui.resources.atlas__marketing__details__save
import tech.ghemotoc.ui.resources.atlas__marketing__details__saveFailed
import tech.ghemotoc.ui.resources.atlas__marketing__details__tooMany
import tech.ghemotoc.ui.resources.atlas__marketing__hints__back_cover_blurb
import tech.ghemotoc.ui.story.interfaceLanguage

/** The longest name and text of the writer's own note (the database's limits). */
private const val LONGEST_DETAIL_NAME = 80
private const val LONGEST_DETAIL_TEXT = 5000

/** The lines a note's field is high before anything is typed. */
private const val NOTE_LINES = 4

/** One ready-made note. */
@Composable
internal fun MarketingNoteWindow(
    note: MarketingNote,
    before: String,
    storySlug: String,
    model: AtlasPageModel<MarketingNotes>,
    onClose: () -> Unit,
) {
    val marketing = LocalGhemotocBackend.current.marketing
    val saving by model.saving.collectAsStateWithLifecycle()
    var words by rememberSaveable { mutableStateOf(before) }
    val title = stringResource(note.title)
    val save = { model.save({ marketing.write(storySlug, note.field, words.trim()) }) { onClose() } }
    WindowPage(
        title,
        onClose,
        buttons = { MainButton(stringResource(Res.string.atlas__marketing__details__save), save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, Res.string.atlas__marketing__details__saveFailed),
        closesOnTapOutside = false,
    ) {
        val hint = note.hint?.let { stringResource(it) } ?: blurbHint(words.length)
        // A text written on the website may be longer; it stays whole until the writer shortens it.
        TextField(title, words, { if (it.length <= note.longest || it.length < words.length) words = it }, hint = hint, minLines = NOTE_LINES)
    }
}

/** "What a reader sees on the back. 102 of 500 characters." */
@Composable
private fun blurbHint(length: Int): String {
    val language = interfaceLanguage()
    val typed = groupedNumber(length, language)
    return stringResource(Res.string.atlas__marketing__hints__back_cover_blurb, typed, groupedNumber(LONGEST_BLURB, language))
}

/** A note of the writer's own. @param detail the note, or null for a new one, which starts with its name. */
@Composable
internal fun MarketingDetailWindow(
    detail: MarketingDetail?,
    storySlug: String,
    model: AtlasPageModel<MarketingNotes>,
    onClose: () -> Unit,
) {
    var isDeleting by rememberSaveable { mutableStateOf(false) }
    when {
        detail == null -> NewDetailWindow(storySlug, model, onClose)
        isDeleting -> DeleteDetailWindow(detail, storySlug, model, onClose) {
            model.failureSeen()
            isDeleting = false
        }
        else -> EditDetailWindow(detail, storySlug, model, onClose, onDelete = { isDeleting = true })
    }
}

@Composable
private fun NewDetailWindow(storySlug: String, model: AtlasPageModel<MarketingNotes>, onClose: () -> Unit) {
    val marketing = LocalGhemotocBackend.current.marketing
    val saving by model.saving.collectAsStateWithLifecycle()
    NameWindow(
        NameWords(
            stringResource(Res.string.atlas__marketing__details__add),
            stringResource(Res.string.atlas__marketing__details__name),
            stringResource(Res.string.atlas__marketing__details__addSubmit),
            stringResource(Res.string.atlas__marketing__details__nameRequired),
        ),
        start = "",
        LONGEST_DETAIL_NAME,
        saving,
        failureWords(saving.failure, whyNot(saving.failure) ?: Res.string.atlas__marketing__details__addFailed),
        onSave = { name -> model.save({ marketing.addDetail(storySlug, name) }) { onClose() } },
        onClose = onClose,
        hint = stringResource(Res.string.atlas__marketing__details__nameHint),
    )
}

@Composable
private fun EditDetailWindow(
    detail: MarketingDetail,
    storySlug: String,
    model: AtlasPageModel<MarketingNotes>,
    onClose: () -> Unit,
    onDelete: () -> Unit,
) {
    val marketing = LocalGhemotocBackend.current.marketing
    val saving by model.saving.collectAsStateWithLifecycle()
    var name by rememberSaveable { mutableStateOf(detail.name) }
    var words by rememberSaveable { mutableStateOf(detail.text) }
    val save = {
        val changed = detail.copy(name = name.trim(), text = words.trim())
        if (name.isNotBlank()) model.save({ marketing.saveDetail(storySlug, changed) }) { onClose() }
    }
    WindowPage(
        stringResource(Res.string.atlas__marketing__details__edit),
        onClose,
        buttons = { MainButton(stringResource(Res.string.atlas__marketing__details__save), save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, whyNot(saving.failure) ?: Res.string.atlas__marketing__details__saveFailed),
        closesOnTapOutside = false,
    ) {
        val missing = stringResource(Res.string.atlas__marketing__details__nameRequired).takeIf { name.isBlank() }
        TextField(stringResource(Res.string.atlas__marketing__details__name), name, { name = it.take(LONGEST_DETAIL_NAME) }, problem = missing)
        TextField(stringResource(Res.string.atlas__bible__entry__body), words, { words = it.take(LONGEST_DETAIL_TEXT) }, minLines = NOTE_LINES)
        LinkButton(stringResource(Res.string.atlas__marketing__details__delete), onDelete, isResting = saving.isBusy)
    }
}

/** "Delete Newsletter and the text in it?" */
@Composable
private fun DeleteDetailWindow(
    detail: MarketingDetail,
    storySlug: String,
    model: AtlasPageModel<MarketingNotes>,
    onDeleted: () -> Unit,
    onKeep: () -> Unit,
) {
    val marketing = LocalGhemotocBackend.current.marketing
    val saving by model.saving.collectAsStateWithLifecycle()
    DeleteWindow(
        DeleteWords(
            stringResource(Res.string.atlas__marketing__details__deleteQuestion, detail.name),
            stringResource(Res.string.atlas__marketing__details__delete),
            stringResource(Res.string.atlas__marketing__details__keep),
        ),
        saving,
        failureWords(saving.failure, Res.string.atlas__marketing__details__deleteFailed),
        onDelete = { model.save({ marketing.deleteDetail(storySlug, detail.id) }) { onDeleted() } },
        onKeep = onKeep,
    )
}

/** The words for a name that is taken or a full list, or null for another failure. */
private fun whyNot(failure: DataResult.Failure?) = when (failure?.hint) {
    "name_taken" -> Res.string.atlas__marketing__details__nameTaken
    "too_many_details" -> Res.string.atlas__marketing__details__tooMany
    else -> null
}
