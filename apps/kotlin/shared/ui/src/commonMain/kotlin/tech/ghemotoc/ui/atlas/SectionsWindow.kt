/*
 * "Manage sections" of the story world: add, rename, move and delete a section
 * (S1-E16-114; BibleSectionsManager.tsx and BibleSectionRow.tsx on the website).
 * Who calls it: WorldPage, from the menu in its bar.
 * What it calls next: AtlasChangeRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.WorldSection
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__emptySectionsOnly
import tech.ghemotoc.ui.resources.atlas__bible__entry__more
import tech.ghemotoc.ui.resources.atlas__bible__sections__add
import tech.ghemotoc.ui.resources.atlas__bible__sections__addFailed
import tech.ghemotoc.ui.resources.atlas__bible__sections__addHeading
import tech.ghemotoc.ui.resources.atlas__bible__sections__addName
import tech.ghemotoc.ui.resources.atlas__bible__sections__confirm
import tech.ghemotoc.ui.resources.atlas__bible__sections__defaultHint
import tech.ghemotoc.ui.resources.atlas__bible__sections__delete
import tech.ghemotoc.ui.resources.atlas__bible__sections__deleteFailed
import tech.ghemotoc.ui.resources.atlas__bible__sections__down
import tech.ghemotoc.ui.resources.atlas__bible__sections__entries
import tech.ghemotoc.ui.resources.atlas__bible__sections__heading
import tech.ghemotoc.ui.resources.atlas__bible__sections__keep
import tech.ghemotoc.ui.resources.atlas__bible__sections__moveFailed
import tech.ghemotoc.ui.resources.atlas__bible__sections__name
import tech.ghemotoc.ui.resources.atlas__bible__sections__nameRequired
import tech.ghemotoc.ui.resources.atlas__bible__sections__notEmpty
import tech.ghemotoc.ui.resources.atlas__bible__sections__up
import tech.ghemotoc.ui.resources.atlas__bible__sections__yes
import tech.ghemotoc.ui.resources.atlas__readers__characters__keptPrivate
import tech.ghemotoc.ui.resources.atlas__readers__item__heading
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.manageChapters__rename
import tech.ghemotoc.ui.resources.manageChapters__save
import tech.ghemotoc.ui.stories.metaLine

/** The step the window is on. */
private enum class SectionStep { List, Add, Rename, Delete }

/** The window; each step takes the place of the one before. @param onReaders opens what readers see of a section, by its ID. */
@Composable
internal fun SectionsWindow(content: WorldContent, model: AtlasPageModel<WorldContent>, onReaders: (String) -> Unit, onClose: () -> Unit) {
    var step by rememberSaveable { mutableStateOf(SectionStep.List) }
    var sectionId by rememberSaveable { mutableStateOf("") }
    val sections = content.world.sections.sortedBy { it.position }
    val section = sections.firstOrNull { it.id == sectionId }
    val back = {
        model.failureSeen()
        step = SectionStep.List
    }
    when {
        step == SectionStep.Add -> AddSectionWindow(content.world.story.slug, model, back)
        step == SectionStep.Rename && section != null -> RenameSectionWindow(section, model, back)
        step == SectionStep.Delete && section != null -> DeleteSectionWindow(section, model, back)
        else -> SectionList(
            sections,
            content,
            model,
            onStep = { next, id ->
                model.failureSeen()
                sectionId = id
                step = next
            },
            onReaders,
            onClose = {
                model.failureSeen()
                onClose()
            },
        )
    }
}

/** Every section, empty ones too, in their order. */
@Composable
private fun SectionList(
    sections: List<WorldSection>,
    content: WorldContent,
    model: AtlasPageModel<WorldContent>,
    onStep: (SectionStep, String) -> Unit,
    onReaders: (String) -> Unit,
    onClose: () -> Unit,
) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    WindowPage(
        stringResource(Res.string.atlas__bible__sections__heading),
        onClose,
        buttons = { MainButton(stringResource(Res.string.atlas__bible__sections__add), onClick = { onStep(SectionStep.Add, "") }) },
        problem = failureWords(saving.failure, Res.string.atlas__bible__sections__moveFailed),
    ) {
        HintLine(stringResource(Res.string.appAtlas__emptySectionsOnly))
        Column {
            sections.forEach { section ->
                val entries = content.world.entries.count { it.sectionId == section.id }
                val move = { places: Int -> model.save({ changes.moveSection(section.id, section.position + places) }) }
                val lines = buildList {
                    add(stringResource(Res.string.manageChapters__rename) to { onStep(SectionStep.Rename, section.id) })
                    if (section != sections.first()) add(stringResource(Res.string.atlas__bible__sections__up) to { move(-1) })
                    if (section != sections.last()) add(stringResource(Res.string.atlas__bible__sections__down) to { move(1) })
                    add(stringResource(Res.string.atlas__readers__item__heading) to { onReaders(section.id) })
                    if (entries == 0) add(stringResource(Res.string.atlas__bible__sections__delete) to { onStep(SectionStep.Delete, section.id) })
                }
                val isPrivate = content.visibility.of(section.id).isPrivate
                SectionRow(sectionName(section.preset, section.name), entries, isPrivate, lines)
            }
        }
    }
}

/** "Keys", "1 entry · Kept private" and the dots. */
@Composable
private fun SectionRow(name: String, entries: Int, isPrivate: Boolean, lines: List<Pair<String, () -> Unit>>) = ListRow(
    name,
    metaLine(
        pluralStringResource(Res.plurals.atlas__bible__sections__entries, entries, entries),
        if (isPrivate) stringResource(Res.string.atlas__readers__characters__keptPrivate) else null,
    ),
    titleLook(),
    onOpen = null,
    after = { ItemMenu(stringResource(Res.string.atlas__bible__entry__more, name), lines) },
)

@Composable
private fun AddSectionWindow(storySlug: String, model: AtlasPageModel<WorldContent>, onBack: () -> Unit) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    NameWindow(
        NameWords(
            stringResource(Res.string.atlas__bible__sections__addHeading),
            stringResource(Res.string.atlas__bible__sections__addName),
            stringResource(Res.string.atlas__bible__sections__add),
            stringResource(Res.string.atlas__bible__sections__nameRequired),
        ),
        start = "",
        LONGEST_SHORT_NAME,
        saving,
        failureWords(saving.failure, Res.string.atlas__bible__sections__addFailed),
        onSave = { name -> model.save({ changes.addSection(storySlug, name) }) { onBack() } },
        onClose = onBack,
    )
}

/** A ready-made section may be left empty: it then has its own name again, in the writer's language. */
@Composable
private fun RenameSectionWindow(section: WorldSection, model: AtlasPageModel<WorldContent>, onBack: () -> Unit) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    val isReadyMade = section.preset != null
    val start = section.name.orEmpty()
    NameWindow(
        NameWords(
            stringResource(Res.string.manageChapters__rename),
            stringResource(Res.string.atlas__bible__sections__name, section.position),
            stringResource(Res.string.manageChapters__save),
            if (isReadyMade) null else stringResource(Res.string.atlas__bible__sections__nameRequired),
        ),
        start,
        LONGEST_SHORT_NAME,
        saving,
        failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed),
        onSave = { name -> if (name == start) onBack() else model.save({ changes.renameSection(section.id, name) }) { onBack() } },
        onClose = onBack,
        hint = if (isReadyMade) stringResource(Res.string.atlas__bible__sections__defaultHint, sectionName(section.preset, null)) else null,
    )
}

/** Nothing brings a section back, so deleting asks first. */
@Composable
private fun DeleteSectionWindow(section: WorldSection, model: AtlasPageModel<WorldContent>, onBack: () -> Unit) {
    val changes = LocalGhemotocBackend.current.atlasChanges
    val saving by model.saving.collectAsStateWithLifecycle()
    // An entry may have come in meanwhile from another device.
    val isFilled = saving.failure?.hint == "not_empty"
    DeleteWindow(
        DeleteWords(
            title = stringResource(Res.string.atlas__bible__sections__delete),
            confirm = stringResource(Res.string.atlas__bible__sections__yes),
            keep = stringResource(Res.string.atlas__bible__sections__keep),
            question = stringResource(Res.string.atlas__bible__sections__confirm, sectionName(section.preset, section.name)),
        ),
        saving,
        failureWords(saving.failure, if (isFilled) Res.string.atlas__bible__sections__notEmpty else Res.string.atlas__bible__sections__deleteFailed),
        onDelete = { model.save({ changes.deleteSection(section.id) }) { onBack() } },
        onKeep = onBack,
    )
}
