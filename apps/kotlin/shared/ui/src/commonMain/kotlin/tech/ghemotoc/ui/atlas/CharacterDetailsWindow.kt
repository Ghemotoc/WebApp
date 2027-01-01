/*
 * The details a writer adds to every character's sheet: the list, a new one, and the name of a
 * group (S1-E16-41; the website's CharacterFieldsSection.tsx and AddDetailForm.tsx).
 * Who calls it: CharacterPage, from the menu.
 * What it calls next: CharacterDetailsRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DetailPlace
import tech.ghemotoc.data.OwnDetail
import tech.ghemotoc.data.place
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__entry__section
import tech.ghemotoc.ui.resources.atlas__characters__details__add
import tech.ghemotoc.ui.resources.atlas__characters__details__addConfirm
import tech.ghemotoc.ui.resources.atlas__characters__details__addGroup
import tech.ghemotoc.ui.resources.atlas__characters__details__failed
import tech.ghemotoc.ui.resources.atlas__characters__details__groupName
import tech.ghemotoc.ui.resources.atlas__characters__details__groupNameHint
import tech.ghemotoc.ui.resources.atlas__characters__details__groupNameRequired
import tech.ghemotoc.ui.resources.atlas__characters__details__groupNameTaken
import tech.ghemotoc.ui.resources.atlas__characters__details__name
import tech.ghemotoc.ui.resources.atlas__characters__details__nameHint
import tech.ghemotoc.ui.resources.atlas__characters__details__nameRequired
import tech.ghemotoc.ui.resources.atlas__characters__details__renameFailed
import tech.ghemotoc.ui.resources.atlas__characters__details__renameGroup
import tech.ghemotoc.ui.resources.atlas__characters__details__save
import tech.ghemotoc.ui.resources.atlas__fieldsSection__failed
import tech.ghemotoc.ui.resources.atlas__fieldsSection__heading
import tech.ghemotoc.ui.resources.atlas__fieldsSection__hint
import tech.ghemotoc.ui.resources.atlas__fieldsSection__none
import tech.ghemotoc.ui.resources.atlas__fieldsSection__remove
import tech.ghemotoc.ui.resources.atlas__fieldsSection__removedNote
import tech.ghemotoc.ui.resources.atlas__fieldsSection__restore
import tech.ghemotoc.ui.resources.atlas__marketing__details__nameTaken

/** The longest name of a detail or a group (the database's limit). */
private const val LONGEST_DETAIL = 60

/** What stands for "a new group" among the places of a new detail. */
private const val NEW_GROUP = "new"

/** The step the window is on. */
private enum class DetailsStep { List, Add, RenameGroup }

/** The window; each step takes the place of the one before. */
@Composable
internal fun CharacterDetailsWindow(storySlug: String, details: List<OwnDetail>, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    var step by rememberSaveable { mutableStateOf(DetailsStep.List) }
    var group by rememberSaveable { mutableStateOf("") }
    val back = {
        model.failureSeen()
        step = DetailsStep.List
    }
    when (step) {
        DetailsStep.Add -> AddDetailWindow(storySlug, details, model, back)
        DetailsStep.RenameGroup -> RenameGroupWindow(storySlug, group, model, back)
        DetailsStep.List -> DetailsList(
            details,
            model,
            onAdd = { step = DetailsStep.Add },
            onRename = {
                group = it
                step = DetailsStep.RenameGroup
            },
            onClose,
        )
    }
}

/** Every detail with Remove or Bring back, then the writer's own groups. */
@Composable
private fun DetailsList(
    details: List<OwnDetail>,
    model: AtlasPageModel<CharacterContent>,
    onAdd: () -> Unit,
    onRename: (String) -> Unit,
    onClose: () -> Unit,
) {
    val saving by model.saving.collectAsStateWithLifecycle()
    WindowPage(
        stringResource(Res.string.atlas__fieldsSection__heading),
        onClose,
        buttons = { MainButton(stringResource(Res.string.atlas__characters__details__add), onAdd) },
        problem = failureWords(saving.failure, Res.string.atlas__fieldsSection__failed),
    ) {
        HintLine(stringResource(if (details.isEmpty()) Res.string.atlas__fieldsSection__none else Res.string.atlas__fieldsSection__hint))
        Column { details.forEach { DetailRow(it, saving.isBusy, model) } }
        val groups = ownGroupNames(details)
        if (groups.isNotEmpty()) {
            SettingsGroup(stringResource(Res.string.atlas__characters__details__renameGroup)) {
                groups.forEach { name -> row { SettingRow(name, onOpen = { onRename(name) }) } }
            }
        }
    }
}

/** One detail. Removing asks nothing, because what was written comes back with it. */
@Composable
private fun DetailRow(detail: OwnDetail, isBusy: Boolean, model: AtlasPageModel<CharacterContent>) {
    val repository = LocalGhemotocBackend.current.characterDetails
    val word = stringResource(if (detail.isHidden) Res.string.atlas__fieldsSection__restore else Res.string.atlas__fieldsSection__remove)
    val line = if (detail.isHidden) stringResource(Res.string.atlas__fieldsSection__removedNote) else placeName(detail.place)
    ListRow(detail.name, line, titleLook(), onOpen = null, after = {
        LinkButton(
            word,
            onClick = { model.save({ repository.setHidden(detail.id, !detail.isHidden) }) },
            Modifier.semantics { contentDescription = "$word: ${detail.name}" },
            isResting = isBusy,
        )
    })
}

/** The place a key stands for. @param newGroup the name typed for a new group. */
private fun placeFor(key: String, details: List<OwnDetail>, newGroup: String): DetailPlace = when (key) {
    NEW_GROUP -> DetailPlace.Own(newGroup)
    else -> (SheetPart.entries.map { it.place } + details.map { it.place }).firstOrNull { it.key == key } ?: DetailPlace.NoGroup
}

/** A name, the group it stands in and, for a new group, that name too. */
@Composable
private fun AddDetailWindow(storySlug: String, details: List<OwnDetail>, model: AtlasPageModel<CharacterContent>, onBack: () -> Unit) {
    val repository = LocalGhemotocBackend.current.characterDetails
    val saving by model.saving.collectAsStateWithLifecycle()
    var name by rememberSaveable { mutableStateOf("") }
    var place by rememberSaveable { mutableStateOf(SheetPart.Basics.place.key) }
    var newGroup by rememberSaveable { mutableStateOf("") }
    var hasTried by rememberSaveable { mutableStateOf(false) }
    val needsGroup = place == NEW_GROUP
    val add: () -> Unit = {
        hasTried = true
        val send = suspend { repository.add(storySlug, name.trim(), placeFor(place, details, newGroup.trim())) }
        if (name.isNotBlank() && (!needsGroup || newGroup.isNotBlank())) model.save(send) { onBack() }
    }
    WindowPage(
        stringResource(Res.string.atlas__characters__details__add),
        onClose = onBack,
        onBack = onBack,
        buttons = { MainButton(stringResource(Res.string.atlas__characters__details__addConfirm), add, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, whyNot(saving.failure, Res.string.atlas__characters__details__failed)),
        closesOnTapOutside = false,
    ) {
        val missing = stringResource(Res.string.atlas__characters__details__nameRequired).takeIf { hasTried && name.isBlank() }
        val hint = stringResource(Res.string.atlas__characters__details__nameHint)
        TextField(stringResource(Res.string.atlas__characters__details__name), name, { name = it.take(LONGEST_DETAIL) }, problem = missing, hint = hint)
        PickRow(stringResource(Res.string.atlas__bible__entry__section), placeChoices(details), place) {
            place = it
            // The group's field is new on the page, so nothing is missing in it yet.
            hasTried = false
        }
        if (needsGroup) NewGroupField(newGroup, isMissing = hasTried && newGroup.isBlank()) { newGroup = it }
    }
}

@Composable
private fun NewGroupField(name: String, isMissing: Boolean, onChange: (String) -> Unit) = TextField(
    stringResource(Res.string.atlas__characters__details__groupName),
    name,
    { onChange(it.take(LONGEST_DETAIL)) },
    problem = stringResource(Res.string.atlas__characters__details__groupNameRequired).takeIf { isMissing },
    hint = stringResource(Res.string.atlas__characters__details__groupNameHint),
)

/** The ready-made groups, the writer's own and "a new one". */
@Composable
private fun placeChoices(details: List<OwnDetail>): List<PickChoice<String>> {
    val known = SheetPart.entries.map { it.place } + ownGroupNames(details).map { DetailPlace.Own(it) }
    return known.map { PickChoice(it.key, placeName(it)) } +
        PickChoice(NEW_GROUP, stringResource(Res.string.atlas__characters__details__addGroup))
}

/** Changes the name of one of the writer's own groups. */
@Composable
private fun RenameGroupWindow(storySlug: String, group: String, model: AtlasPageModel<CharacterContent>, onBack: () -> Unit) {
    val repository = LocalGhemotocBackend.current.characterDetails
    val saving by model.saving.collectAsStateWithLifecycle()
    NameWindow(
        NameWords(
            stringResource(Res.string.atlas__characters__details__renameGroup),
            stringResource(Res.string.atlas__characters__details__groupName),
            stringResource(Res.string.atlas__characters__details__save),
            stringResource(Res.string.atlas__characters__details__groupNameRequired),
        ),
        group,
        LONGEST_DETAIL,
        saving,
        failureWords(saving.failure, whyNot(saving.failure, Res.string.atlas__characters__details__renameFailed)),
        onSave = { name -> model.save({ repository.renameGroup(storySlug, group, name) }) { onBack() } },
        onClose = onBack,
    )
}

/** The words for a name that is taken, or [usual]. */
private fun whyNot(failure: DataResult.Failure?, usual: StringResource): StringResource = when (failure?.hint) {
    "detail_name_taken" -> Res.string.atlas__marketing__details__nameTaken
    "name_taken" -> Res.string.atlas__characters__details__groupNameTaken
    else -> usual
}
