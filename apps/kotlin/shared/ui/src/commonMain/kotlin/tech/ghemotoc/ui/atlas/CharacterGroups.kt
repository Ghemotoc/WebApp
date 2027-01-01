/*
 * The groups of a character's sheet as the writer sees them: the ready-made lines, the writer's own
 * details and the window that fills them in (S1-E16-41; the website's CharacterSheetGroup.tsx).
 * Who calls it: CharacterPage.
 * What it calls next: CharacterDetailsRepository.fillIn().
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCast
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.DetailPlace
import tech.ghemotoc.data.OwnDetail
import tech.ghemotoc.data.place
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.HeadingWithLink
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__bible__entry__edit
import tech.ghemotoc.ui.resources.atlas__characters__custom__heading
import tech.ghemotoc.ui.resources.atlas__characters__groups__basics
import tech.ghemotoc.ui.resources.atlas__characters__groups__inTheStory
import tech.ghemotoc.ui.resources.atlas__characters__groups__inside
import tech.ghemotoc.ui.resources.atlas__characters__groups__lookAndVoice
import tech.ghemotoc.ui.resources.atlas__characters__hints__age_or_born
import tech.ghemotoc.ui.resources.atlas__characters__hints__also_known_as
import tech.ghemotoc.ui.resources.atlas__characters__hints__life_status
import tech.ghemotoc.ui.resources.atlas__characters__hints__summary
import tech.ghemotoc.ui.resources.atlas__readers__item__saveFailed
import tech.ghemotoc.ui.resources.atlas__series__join__pair__noLines
import tech.ghemotoc.ui.resources.manageChapters__save
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The longest text one line of a sheet takes (the database's limit). */
private const val LONGEST_LINE = 20_000

/** The lines a longer text's field is high before anything is typed. */
private const val TEXT_LINES = 2

/** The four ready-made groups. @property code the database's name. @property fields their lines. */
internal enum class SheetPart(val code: String, val title: StringResource, val fields: List<SheetField>) {
    Basics("basics", Res.string.atlas__characters__groups__basics, listOf(summaryLine) + basics),
    LookAndVoice("look_and_voice", Res.string.atlas__characters__groups__lookAndVoice, lookAndVoice),
    Inside("inside", Res.string.atlas__characters__groups__inside, inside),
    InTheStory("in_the_story", Res.string.atlas__characters__groups__inTheStory, inTheStory),
    ;

    val place: DetailPlace get() = DetailPlace.Sheet(code)
}

/** One group of the sheet. @property details the writer's own, without the removed ones. */
internal class SheetGroup(val place: DetailPlace, val fields: List<SheetField>, val details: List<OwnDetail>)

/** A name for the group that survives a turn of the phone. */
internal val DetailPlace.key: String
    get() = when (this) {
        is DetailPlace.Sheet -> "sheet:$code"
        is DetailPlace.Own -> "own:$name"
        DetailPlace.NoGroup -> "none"
    }

/** The names of the writer's own groups that show, in the order they were made. */
internal fun ownGroupNames(details: List<OwnDetail>): List<String> = details.filter { !it.isHidden }.mapNotNull { it.ownGroup }.distinct()

/** The ready-made groups, then the writer's own, then the details without a group. */
internal fun sheetGroups(cast: AtlasCast): List<SheetGroup> {
    val shown = cast.details.filter { !it.isHidden }.groupBy { it.place }
    val readyMade = SheetPart.entries.map { SheetGroup(it.place, it.fields, shown[it.place].orEmpty()) }
    val own = ownGroupNames(cast.details).map { DetailPlace.Own(it) }.map { SheetGroup(it, emptyList(), shown[it].orEmpty()) }
    val loose = shown[DetailPlace.NoGroup]?.let { SheetGroup(DetailPlace.NoGroup, emptyList(), it) }
    return readyMade + own + listOfNotNull(loose)
}

/** The group's name, as the writer reads it. */
@Composable
internal fun placeName(place: DetailPlace): String = when (place) {
    is DetailPlace.Sheet -> SheetPart.entries.firstOrNull { it.code == place.code }?.let { stringResource(it.title) }.orEmpty()
    is DetailPlace.Own -> place.name
    DetailPlace.NoGroup -> stringResource(Res.string.atlas__characters__custom__heading)
}

/** A line with something in it. @property name null for a line that needs no name. */
private class FilledLine(val name: String?, val text: String)

/** The heading with Edit, and what is filled in; a hint when nothing is. */
@Composable
internal fun GroupOnSheet(group: SheetGroup, character: AtlasCharacter, onEdit: () -> Unit) {
    val title = placeName(group.place)
    val edit = stringResource(Res.string.atlas__bible__entry__edit)
    PageSection(top = GhemotocSpace.section) {
        Column {
            HeadingWithLink(title, edit, "$edit: $title", onEdit)
            val lines = filledLines(group, character)
            when {
                lines.isEmpty() -> HintLine(stringResource(Res.string.atlas__series__join__pair__noLines))
                group.place == SheetPart.Basics.place -> SettingsGroup {
                    lines.forEach { line -> row { SettingRow(line.name.orEmpty(), onOpen = null, value = line.text) } }
                }
                else -> LinesAsText(lines)
            }
        }
    }
}

/** The lines that show; the summary stands under the name already. */
@Composable
private fun filledLines(group: SheetGroup, character: AtlasCharacter): List<FilledLine> {
    val isNamed = group.place != SheetPart.LookAndVoice.place
    val readyMade = group.fields.filter { it != summaryLine }.mapNotNull { line ->
        val name = stringResource(line.name)
        character.detail(line.field)?.let { FilledLine(name.takeIf { isNamed }, it) }
    }
    val own = group.details.mapNotNull { detail ->
        character.ownValues[detail.id]?.takeIf { it.isNotBlank() }?.let { FilledLine(detail.name, it) }
    }
    return readyMade + own
}

@Composable
private fun LinesAsText(lines: List<FilledLine>) {
    Column(Modifier.padding(top = GhemotocSpace.tiny), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        lines.forEach { line ->
            Column {
                line.name?.let { FieldLabel(it) }
                Text(withoutLinkMarks(line.text), style = GhemotocText.body, color = GhemotocTokens.colors.body)
            }
        }
    }
}

/** A field of the window. @property id the line's name, or the ID of the writer's own detail. */
private class GroupField(val id: String, val isOwn: Boolean, val name: String, val hint: String?, val before: String)

/** Every line of one group, filled in or not. */
@Composable
internal fun GroupWindow(group: SheetGroup, character: AtlasCharacter, model: AtlasPageModel<CharacterContent>, onClose: () -> Unit) {
    val repository = LocalGhemotocBackend.current.characterDetails
    val saving by model.saving.collectAsStateWithLifecycle()
    val fields = fieldsOf(group, character)
    var typed by rememberSaveable { mutableStateOf(fields.map { it.before }) }
    val save: () -> Unit = {
        // Only what changed goes out, so a line changed on another device meanwhile stays.
        val changed = fields.zip(typed.map { it.trim() }).filter { (field, words) -> field.before != words }
        val (own, sheet) = changed.partition { (field, _) -> field.isOwn }
        val send = suspend { repository.fillIn(character.id, linesOf(sheet), linesOf(own)) }
        if (changed.isEmpty()) onClose() else model.save(send) { onClose() }
    }
    WindowPage(
        placeName(group.place),
        onClose,
        buttons = { MainButton(stringResource(Res.string.manageChapters__save), save, isResting = saving.isBusy) },
        problem = failureWords(saving.failure, Res.string.atlas__readers__item__saveFailed),
        closesOnTapOutside = false,
    ) {
        fields.forEachIndexed { place, field ->
            TextField(
                field.name,
                typed.getOrElse(place) { field.before },
                onValueChange = { words -> typed = typed.mapIndexed { index, old -> if (index == place) words.take(LONGEST_LINE) else old } },
                hint = field.hint,
                minLines = if (group.place == SheetPart.Basics.place) 1 else TEXT_LINES,
            )
        }
    }
}

private fun linesOf(changed: List<Pair<GroupField, String>>): Map<String, String> = changed.associate { (field, words) -> field.id to words }

@Composable
private fun fieldsOf(group: SheetGroup, character: AtlasCharacter): List<GroupField> {
    val readyMade = group.fields.map { line ->
        val hint = hintFor(line.field)?.let { stringResource(it) }
        GroupField(line.field, isOwn = false, stringResource(line.name), hint, character.detail(line.field).orEmpty())
    }
    return readyMade + group.details.map { GroupField(it.id, isOwn = true, it.name, hint = null, character.ownValues[it.id].orEmpty()) }
}

/** The help line under a field, for the few that need one. */
private fun hintFor(field: String): StringResource? = when (field) {
    AtlasCharacter.SUMMARY -> Res.string.atlas__characters__hints__summary
    "also_known_as" -> Res.string.atlas__characters__hints__also_known_as
    "age_or_born" -> Res.string.atlas__characters__hints__age_or_born
    "life_status" -> Res.string.atlas__characters__hints__life_status
    else -> null
}
