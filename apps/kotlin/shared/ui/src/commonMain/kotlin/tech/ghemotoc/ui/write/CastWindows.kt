/*
 * The characters of a play: the list, and the form of one character (S1-E16-43; the website's
 * PlayCastPanel and PlayCastForm, board D14).
 * Who calls it: EditorWindows.kt. "Add" over the keyboard opens the form at once.
 * What it calls next: EditorTools, which saves the whole cast and puts a new name into the text.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.inbox.Words
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__play__cast__add
import tech.ghemotoc.ui.resources.editor__play__cast__changeHeading
import tech.ghemotoc.ui.resources.editor__play__cast__empty
import tech.ghemotoc.ui.resources.editor__play__cast__heading
import tech.ghemotoc.ui.resources.editor__play__cast__intro
import tech.ghemotoc.ui.resources.editor__play__cast__missingName
import tech.ghemotoc.ui.resources.editor__play__cast__name
import tech.ghemotoc.ui.resources.editor__play__cast__newHeading
import tech.ghemotoc.ui.resources.editor__play__cast__note
import tech.ghemotoc.ui.resources.editor__play__cast__noteHint
import tech.ghemotoc.ui.resources.editor__play__cast__problems__bad_name
import tech.ghemotoc.ui.resources.editor__play__cast__problems__bad_note
import tech.ghemotoc.ui.resources.editor__play__cast__problems__duplicate_name
import tech.ghemotoc.ui.resources.editor__play__cast__problems__too_many
import tech.ghemotoc.ui.resources.editor__play__cast__remove
import tech.ghemotoc.ui.resources.editor__play__cast__save
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The most characters of a play, and the longest note about one (src/schemas/playCast.ts). */
private const val MOST_CHARACTERS = 60
private const val LONGEST_CAST_NOTE = 80

/** The cast; a row opens its character. */
@Composable
internal fun CastWindow(place: ChapterPlace, page: ChapterEditorState, tools: EditorTools) {
    val add = { tools.open(EditorWindow.Character(member = null, name = "", goesToCast = true), page) }
    WindowPage(
        stringResource(Res.string.editor__play__cast__heading),
        { tools.close(page) },
        buttons = { QuietButton(stringResource(Res.string.editor__play__cast__add), add, icon = GhemotocIcons.Plus) },
    ) {
        if (place.cast.isEmpty()) {
            WindowText(stringResource(Res.string.editor__play__cast__empty))
        } else {
            SettingsGroup(hint = stringResource(Res.string.editor__play__cast__intro)) {
                place.cast.forEach { member ->
                    row {
                        SettingRow(
                            member.name,
                            { tools.open(EditorWindow.Character(member, member.name, goesToCast = true), page) },
                            line = member.note.ifBlank { null },
                        )
                    }
                }
            }
        }
    }
}

/** One character: the name, a short note, Save, and Remove for one on the list. */
@Composable
internal fun CharacterWindow(open: EditorWindow.Character, place: ChapterPlace, page: ChapterEditorState, tools: EditorTools) {
    val member = open.member
    var name by rememberSaveable { mutableStateOf(open.name) }
    var note by rememberSaveable { mutableStateOf(member?.note.orEmpty()) }
    var isChecked by rememberSaveable { mutableStateOf(false) }
    val problem = nameProblem(name, others = place.cast.filter { it != member }.map { it.name })
    val isNoteTooLong = note.trim().length > LONGEST_CAST_NOTE
    val save = {
        isChecked = true
        if (problem == null && !isNoteTooLong) tools.saveCharacter(place, page, member, CastMember(name.trim(), note.trim()))
    }
    val title = if (member == null) {
        stringResource(Res.string.editor__play__cast__newHeading)
    } else {
        stringResource(Res.string.editor__play__cast__changeHeading, member.name)
    }
    WindowPage(
        title,
        { tools.close(page) },
        closesOnTapOutside = false,
        problem = tools.failure?.let { stringResource(it) },
        buttons = {
            MainButton(stringResource(Res.string.editor__play__cast__save), save, isResting = tools.isBusy)
            if (member != null) {
                QuietButton(
                    stringResource(Res.string.editor__play__cast__remove),
                    { tools.removeCharacter(place, page, member) },
                    isResting = tools.isBusy,
                )
            }
        },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.wide)) {
            TextField(
                stringResource(Res.string.editor__play__cast__name),
                name,
                {
                    name = it.replace('\n', ' ')
                    isChecked = false
                },
                fieldModifier = rememberFirstField(),
                typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Words, imeAction = ImeAction.Next)),
                problem = if (isChecked && problem != null) stringResource(problem) else null,
            )
            TextField(
                stringResource(Res.string.editor__play__cast__note),
                note,
                { note = it.replace('\n', ' ') },
                typing = FieldTyping(
                    KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Done),
                    onKeyboardDone = save,
                ),
                hint = stringResource(Res.string.editor__play__cast__noteHint),
                problem = if (isNoteTooLong) stringResource(Res.string.editor__play__cast__problems__bad_note) else null,
            )
        }
    }
}

/** What is wrong with a character's name, or null. @param others the names already on the list. */
private fun nameProblem(name: String, others: List<String>): StringResource? {
    val typed = name.trim()
    return when {
        typed.isEmpty() -> Res.string.editor__play__cast__missingName
        typed.length > LONGEST_CHARACTER_NAME -> Res.string.editor__play__cast__problems__bad_name
        others.any { it.equals(typed, ignoreCase = true) } -> Res.string.editor__play__cast__problems__duplicate_name
        others.size >= MOST_CHARACTERS -> Res.string.editor__play__cast__problems__too_many
        else -> null
    }
}
