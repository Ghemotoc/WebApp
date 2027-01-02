/*
 * The windows over the editor's page: footnote, link, picture, layout, kind, the play's cast
 * and the chapter's plan (S1-E16-43 and S1-E16-41; boards D13, D25c and D25d of 28 Dec 2026).
 * Who calls it: ChapterEditorScreen.
 * What it calls next: EditorTools and ChapterEditorState; PictureWindows.kt and CastWindows.kt for
 * the longer ones, ChapterPlanWindow for the plan, TimerWindow for the writing timer.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.HOW_TO_LAYOUT
import tech.ghemotoc.data.RECIPE_LAYOUT
import tech.ghemotoc.data.isFieldLayout
import tech.ghemotoc.ui.atlas.ChapterPlanWindow
import tech.ghemotoc.ui.atlas.PlanOf
import tech.ghemotoc.ui.atlas.planNumber
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__format__footnoteHint
import tech.ghemotoc.ui.resources.appWrite__layoutHint__how_to
import tech.ghemotoc.ui.resources.appWrite__layoutHint__play
import tech.ghemotoc.ui.resources.appWrite__layoutHint__poem
import tech.ghemotoc.ui.resources.appWrite__layoutHint__prose
import tech.ghemotoc.ui.resources.appWrite__layoutHint__recipe
import tech.ghemotoc.ui.resources.common__pictures__failed__wrong_type
import tech.ghemotoc.ui.resources.editor__errors__footnoteTooLong
import tech.ghemotoc.ui.resources.editor__errors__tooManyPictures
import tech.ghemotoc.ui.resources.editor__footnote__done
import tech.ghemotoc.ui.resources.editor__footnote__label
import tech.ghemotoc.ui.resources.editor__footnote__remove
import tech.ghemotoc.ui.resources.editor__footnote__textLabel
import tech.ghemotoc.ui.resources.editor__kind__label
import tech.ghemotoc.ui.resources.editor__layout__label
import tech.ghemotoc.ui.resources.editor__layout__options__how_to
import tech.ghemotoc.ui.resources.editor__layout__options__play
import tech.ghemotoc.ui.resources.editor__layout__options__poem
import tech.ghemotoc.ui.resources.editor__layout__options__prose
import tech.ghemotoc.ui.resources.editor__layout__options__recipe
import tech.ghemotoc.ui.resources.editor__link__add
import tech.ghemotoc.ui.resources.editor__link__heading
import tech.ghemotoc.ui.resources.editor__link__invalid
import tech.ghemotoc.ui.resources.editor__link__remove
import tech.ghemotoc.ui.resources.editor__link__urlHint
import tech.ghemotoc.ui.resources.editor__link__urlLabel
import tech.ghemotoc.ui.resources.editor__play__cast__renamed
import tech.ghemotoc.ui.resources.editor__poem__alignmentFailed
import tech.ghemotoc.ui.resources.editor__poem__lineNumbers
import tech.ghemotoc.ui.resources.editor__poem__lineNumbersNote
import tech.ghemotoc.ui.resources.editor__toolbar__link
import tech.ghemotoc.ui.stories.chapterKindName
import tech.ghemotoc.ui.stories.chapterKinds
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The window that is open now, if any.
 *
 * @param page the text it works on, or null on a page of fields, which has only the layout and the kind.
 * @param onKindChanged the list of chapters is old.
 */
@Composable
internal fun EditorWindows(place: ChapterPlace, page: ChapterEditorState?, tools: EditorTools, onKindChanged: () -> Unit) {
    when (val open = tools.window) {
        EditorWindow.Layout -> LayoutWindow(place, page, tools)
        EditorWindow.Kind -> KindWindow(place, page, tools, onKindChanged)
        EditorWindow.Plan -> ChapterPlanWindow(planOf(place), isInAtlas = false) { tools.close(page) }
        EditorWindow.Timer -> TimerWindow(LocalGhemotocBackend.current.writingDesk.timer) { tools.close(page) }
        else -> if (page != null) TextWindows(open, place, page, tools)
    }
}

/** The windows about the words of a text. */
@Composable
private fun TextWindows(open: EditorWindow?, place: ChapterPlace, page: ChapterEditorState, tools: EditorTools) {
    val close = { tools.close(page) }
    when (open) {
        is EditorWindow.Footnote -> FootnoteWindow(open, page, close)
        is EditorWindow.Link -> LinkWindow(open.address, page, close)
        is EditorWindow.NewPicture -> {
            val photo = PhotoToSend(open.picked, open.replaced?.alt.orEmpty(), isReplacing = open.replaced != null)
            NewPictureWindow(photo, tools, close) { alt -> tools.sendPicture(place, page, alt) }
        }
        is EditorWindow.AltText -> AltTextWindow(open.picture.alt, close) { alt ->
            page.changePicture(open.picture, alt = alt)
            close()
        }
        EditorWindow.Cast -> CastWindow(place, page, tools)
        is EditorWindow.Character -> CharacterWindow(open, place, page, tools)
        EditorWindow.Layout, EditorWindow.Kind, EditorWindow.Plan, EditorWindow.Timer, null -> Unit
    }
}

/** The chapter as its plan names it; a poem is "this chapter", as on the website. */
private fun planOf(place: ChapterPlace): PlanOf {
    val number = if (place.layout == WritingLayout.Poem.code) null else planNumber(place.kind, place.number)
    return PlanOf(place.code, place.storySlug, number)
}

/** The lines a footnote's field is high before anything is typed. */
private const val NOTE_LINES = 3

/** Puts the cursor in the window's first field. */
@Composable
internal fun rememberFirstField(): Modifier {
    val field = remember { FocusRequester() }
    LaunchedEffect(field) { field.requestFocus() }
    return Modifier.focusRequester(field)
}

/** "Footnote 1": its words, Done and Remove. Done without words leaves no footnote behind. */
@Composable
private fun FootnoteWindow(open: EditorWindow.Footnote, page: ChapterEditorState, onClose: () -> Unit) {
    val spot = open.spot
    var words by rememberSaveable { mutableStateOf(spot?.words.orEmpty()) }
    val isTooLong = words.trim().length > LONGEST_NOTE
    val title = stringResource(Res.string.editor__footnote__label, open.number)
    val done = {
        val note = words.trim()
        if (!isTooLong) {
            page.takePlaceBack()
            when {
                note.isNotEmpty() -> page.setNote(spot, note)
                spot != null -> page.removeNote(spot)
            }
            onClose()
        }
    }
    WindowPage(
        title,
        onClose,
        closesOnTapOutside = false,
        buttons = {
            MainButton(stringResource(Res.string.editor__footnote__done), done)
            if (spot != null) {
                QuietButton(stringResource(Res.string.editor__footnote__remove), {
                    page.removeNote(spot)
                    onClose()
                })
            }
        },
    ) {
        TextField(
            stringResource(Res.string.editor__footnote__textLabel, open.number),
            words,
            { words = it.replace('\n', ' ') },
            fieldModifier = rememberFirstField(),
            typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
            hint = stringResource(Res.string.appWrite__format__footnoteHint),
            problem = if (isTooLong) stringResource(Res.string.editor__errors__footnoteTooLong) else null,
            minLines = NOTE_LINES,
        )
    }
}

/** Where the selected words go. @param now the address they have, or null. */
@Composable
private fun LinkWindow(now: String?, page: ChapterEditorState, onClose: () -> Unit) {
    var address by rememberSaveable { mutableStateOf(now.orEmpty()) }
    val hadLink = now != null
    var isWrong by rememberSaveable { mutableStateOf(false) }
    val set = { next: String? ->
        page.takePlaceBack()
        page.setLink(next)
        onClose()
    }
    val add = {
        val typed = address.trim()
        if (isAllowedAddress(typed)) set(typed) else isWrong = true
    }
    WindowPage(
        stringResource(if (hadLink) Res.string.editor__toolbar__link else Res.string.editor__link__heading),
        onClose,
        closesOnTapOutside = false,
        buttons = {
            MainButton(stringResource(if (hadLink) Res.string.editor__footnote__done else Res.string.editor__link__add), add)
            if (hadLink) QuietButton(stringResource(Res.string.editor__link__remove), { set(null) })
        },
    ) {
        TextField(
            stringResource(Res.string.editor__link__urlLabel),
            address,
            {
                address = it
                isWrong = false
            },
            fieldModifier = rememberFirstField(),
            typing = FieldTyping(KeyboardOptions(keyboardType = KeyboardType.Uri, imeAction = ImeAction.Done), onKeyboardDone = add),
            hint = stringResource(Res.string.editor__link__urlHint),
            problem = if (isWrong) stringResource(Res.string.editor__link__invalid) else null,
        )
    }
}

/** The layouts, each with its name and what it is for; for a poem also its line numbers. */
@Composable
private fun LayoutWindow(place: ChapterPlace, page: ChapterEditorState?, tools: EditorTools) {
    LaunchedEffect(tools) { tools.readLayouts() }
    // The chapter's own layout is always there, also where a new recipe isn't offered any more.
    val offered = layoutChoices.filter { !isFieldLayout(it.code) || tools.offersRecipes || it.code == place.layout }
    WindowPage(stringResource(Res.string.editor__layout__label), { tools.close(page) }) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            // Right over the choices, so it is in sight and read out when it comes.
            FailureLine(tools)
            ChoiceRows(
                offered,
                offered.find { it.code == place.layout },
                nameOf = { stringResource(it.name) },
                hintOf = { stringResource(it.hint) },
                onPick = { tools.setLayout(it.code, place.layout, page) },
            )
            if (place.layout == WritingLayout.Poem.code) {
                SwitchRow(
                    stringResource(Res.string.editor__poem__lineNumbers),
                    stringResource(Res.string.editor__poem__lineNumbersNote),
                    place.hasLineNumbers,
                    tools::setLineNumbers,
                )
            }
        }
    }
}

/** A layout in the window. @property code what the database calls it. */
private class LayoutChoice(val code: String, val name: StringResource, val hint: StringResource)

private val layoutChoices = listOf(
    LayoutChoice(WritingLayout.Prose.code, Res.string.editor__layout__options__prose, Res.string.appWrite__layoutHint__prose),
    LayoutChoice(WritingLayout.Play.code, Res.string.editor__layout__options__play, Res.string.appWrite__layoutHint__play),
    LayoutChoice(WritingLayout.Poem.code, Res.string.editor__layout__options__poem, Res.string.appWrite__layoutHint__poem),
    LayoutChoice(RECIPE_LAYOUT, Res.string.editor__layout__options__recipe, Res.string.appWrite__layoutHint__recipe),
    LayoutChoice(HOW_TO_LAYOUT, Res.string.editor__layout__options__how_to, Res.string.appWrite__layoutHint__how_to),
)

/** Chapter, prologue, epilogue and the rest. */
@Composable
private fun KindWindow(place: ChapterPlace, page: ChapterEditorState?, tools: EditorTools, onChanged: () -> Unit) {
    WindowPage(stringResource(Res.string.editor__kind__label), { tools.close(page) }) {
        FailureLine(tools)
        ChoiceRows(
            chapterKinds,
            place.kind,
            nameOf = { stringResource(chapterKindName(it)) },
            onPick = { tools.setKind(it, page, onChanged) },
        )
    }
}

/** Why the last change wasn't made. */
@Composable
internal fun FailureLine(tools: EditorTools) {
    tools.failure?.let { ProblemLine(stringResource(it)) }
}

/** What the page says for a moment, at its foot. */
@Composable
internal fun EditorNoticeLine(tools: EditorTools, modifier: Modifier = Modifier) {
    val notice = tools.notice
    val words = when (notice) {
        null -> null
        EditorNotice.TooManyPictures -> stringResource(Res.string.editor__errors__tooManyPictures)
        EditorNotice.NotAPicture -> stringResource(Res.string.common__pictures__failed__wrong_type)
        EditorNotice.AlignmentFailed -> stringResource(Res.string.editor__poem__alignmentFailed)
        is EditorNotice.Renamed -> pluralStringResource(Res.plurals.editor__play__cast__renamed, notice.count, notice.count, notice.name)
    }
    Notice(words, tools::noticeShown, modifier, event = notice)
}
