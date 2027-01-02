/*
 * The windows of an act: its name when it is new, and the name and the end of one that is there
 * (S1-E16-28 and S1-E16-113; AddActForm.tsx and EditActForm.tsx on the website).
 * Who calls it: StorylinePage.
 * What it calls next: AtlasRepository.addAct(); AtlasChangeRepository.renameAct() and deleteAct().
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ActChapters
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__newAct
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__addFailed
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__addSubmit
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__delete
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__deleteFailed
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__deleteQuestion
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__deleteQuestionEmpty
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__edit
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__keep
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__name
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__nameRequired
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__nameTaken
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__save
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__saveFailed
import tech.ghemotoc.ui.resources.atlas__storyline__board__acts__tooMany

/** Asks for the name of a new act, which goes after the last one. */
@Composable
internal fun NewActWindow(storySlug: String, model: AtlasPageModel<StorylineContent>, onClose: () -> Unit) {
    val atlas = LocalGhemotocBackend.current.atlas
    val saving by model.saving.collectAsStateWithLifecycle()
    val close = {
        model.failureSeen()
        onClose()
    }
    NameWindow(
        actWords(Res.string.appAtlas__newAct, Res.string.atlas__storyline__board__acts__addSubmit),
        start = "",
        LONGEST_SHORT_NAME,
        saving,
        actFailure(saving.failure, Res.string.atlas__storyline__board__acts__addFailed),
        onSave = { name -> model.save({ atlas.addAct(storySlug, name) }) { close() } },
        onClose = close,
    )
}

/**
 * Renames an act or deletes it. Nothing brings an act back, so deleting asks first and says what
 * happens to its chapters.
 *
 * @param number which act it is, for its name in the question.
 */
@Composable
internal fun EditActWindow(
    storySlug: String,
    number: Int,
    part: ActChapters,
    model: AtlasPageModel<StorylineContent>,
    onClosed: () -> Unit,
) {
    val act = part.act ?: return
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    var isAsking by rememberSaveable { mutableStateOf(false) }
    val close = {
        model.failureSeen()
        onClosed()
    }
    val ask = { isOpen: Boolean ->
        model.failureSeen()
        isAsking = isOpen
    }
    val delete = stringResource(Res.string.atlas__storyline__board__acts__delete)
    if (isAsking) {
        DeleteWindow(
            DeleteWords(
                title = delete,
                confirm = delete,
                keep = stringResource(Res.string.atlas__storyline__board__acts__keep),
                question = deleteQuestion(actHeading(number, act.name), part.chapters.size),
            ),
            saving,
            failureWords(saving.failure, Res.string.atlas__storyline__board__acts__deleteFailed),
            onDelete = { model.save({ changes.deleteAct(storySlug, act.id) }) { close() } },
            onKeep = { ask(false) },
        )
        return
    }
    NameWindow(
        actWords(Res.string.atlas__storyline__board__acts__edit, Res.string.atlas__storyline__board__acts__save),
        start = act.name,
        LONGEST_SHORT_NAME,
        saving,
        actFailure(saving.failure, Res.string.atlas__storyline__board__acts__saveFailed),
        onSave = { name -> if (name == act.name) close() else model.save({ changes.renameAct(storySlug, act.id, name) }) { close() } },
        onClose = close,
        otherButton = { QuietButton(delete, onClick = { ask(true) }) },
    )
}

/** "Delete Act 2? 3 chapters stay in the book, under No act." */
@Composable
private fun deleteQuestion(name: String, chapters: Int): String = when (chapters) {
    0 -> stringResource(Res.string.atlas__storyline__board__acts__deleteQuestionEmpty, name)
    else -> pluralStringResource(Res.plurals.atlas__storyline__board__acts__deleteQuestion, chapters, name, chapters)
}

@Composable
private fun actWords(title: StringResource, button: StringResource) = NameWords(
    stringResource(title),
    stringResource(Res.string.atlas__storyline__board__acts__name),
    stringResource(button),
    stringResource(Res.string.atlas__storyline__board__acts__nameRequired),
)

/** Why a name didn't save: another act has it, there are too many, or [usual]. */
@Composable
private fun actFailure(failure: DataResult.Failure?, usual: StringResource): String? = failureWords(
    failure,
    when (failure?.hint) {
        "name_taken" -> Res.string.atlas__storyline__board__acts__nameTaken
        "too_many_acts" -> Res.string.atlas__storyline__board__acts__tooMany
        else -> usual
    },
)
