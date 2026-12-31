/*
 * The foot of the editor: "Saved · 1,240 words", or the buttons for the words while the writer is
 * typing (S1-E16-13, S1-E16-43; boards D05, X23, D14 and D15). On a tablet both stand there always.
 * Who calls it: ChapterEditorScreen. It stays above the keyboard.
 * What it calls next: ChapterEditorState for the text, EditorTools for the windows, and FormatButton.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.HorizontalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.POEM_CENTRED
import tech.ghemotoc.data.POEM_LEFT
import tech.ghemotoc.data.SaveState
import tech.ghemotoc.data.isOn
import tech.ghemotoc.ui.components.AddChip
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__format__stanza
import tech.ghemotoc.ui.resources.editor__insert__sceneBreak
import tech.ghemotoc.ui.resources.editor__pictureDialog__heading
import tech.ghemotoc.ui.resources.editor__play__blocksShort__act
import tech.ghemotoc.ui.resources.editor__play__blocksShort__direction
import tech.ghemotoc.ui.resources.editor__play__blocksShort__line
import tech.ghemotoc.ui.resources.editor__play__blocksShort__name
import tech.ghemotoc.ui.resources.editor__play__blocks__act
import tech.ghemotoc.ui.resources.editor__play__blocks__direction
import tech.ghemotoc.ui.resources.editor__play__blocks__line
import tech.ghemotoc.ui.resources.editor__play__blocks__name
import tech.ghemotoc.ui.resources.editor__play__cast__add
import tech.ghemotoc.ui.resources.editor__play__nameBar__add
import tech.ghemotoc.ui.resources.editor__play__nameBar__label
import tech.ghemotoc.ui.resources.editor__play__suggestions__add
import tech.ghemotoc.ui.resources.editor__play__toolbarLabel
import tech.ghemotoc.ui.resources.editor__poem__toolbarLabel
import tech.ghemotoc.ui.resources.editor__toolbar__alignCentre
import tech.ghemotoc.ui.resources.editor__toolbar__bold
import tech.ghemotoc.ui.resources.editor__toolbar__footnote
import tech.ghemotoc.ui.resources.editor__toolbar__indent
import tech.ghemotoc.ui.resources.editor__toolbar__italic
import tech.ghemotoc.ui.resources.editor__toolbar__label
import tech.ghemotoc.ui.resources.editor__toolbar__link
import tech.ghemotoc.ui.resources.editor__toolbar__list
import tech.ghemotoc.ui.resources.editor__toolbar__outdent
import tech.ghemotoc.ui.resources.editor__toolbar__stanza
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Drawn letters, the same in every language; their names are read out instead. */
private const val BOLD_SIGN = "B"
private const val ITALIC_SIGN = "I"

/**
 * The foot of the page: where the text is safe and how long it is, or the buttons for the words
 * while the writer is typing.
 *
 * @param place the chapter.
 * @param parts what the page puts here: the text the buttons work on, and the line without a cursor.
 */
@Composable
internal fun EditorFoot(place: ChapterPlace, tools: EditorTools, parts: EditorPageParts) {
    val isWide = hasSideMenu(windowSize())
    val page = parts.active.takeIf { tools.isWriting || isWide }
    val colors = GhemotocTokens.colors
    // The line keeps the foot apart from the words that scroll under it.
    if (parts.hasLineOverFoot || page != null && isWide) HorizontalDivider(color = colors.border)
    Column(
        Modifier.fillMaxWidth()
            .background(if (page != null && !isWide) colors.navGlass else colors.editorPaper)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)),
    ) {
        if (page == null) {
            Box(Modifier.fillMaxWidth().heightIn(min = GhemotocSize.touch), Alignment.Center) { SavedLine(parts.savedLine()) }
        } else {
            if (page.layout == WritingLayout.Play) CastChips(place, page, tools)
            val buttons = @Composable { FormatButtons(place, page, tools, parts.onAddPicture) }
            if (isWide) WideFoot(page.layout, parts.savedLine(), buttons) else FormatBar(page.layout, buttons)
        }
    }
}

/** "Saved · 1,240 words". */
@Composable
internal fun savedWords(page: ChapterEditorState, save: SaveState): String {
    val count = remember(page.body) { wordCount(page.body) }
    val word = saveWord(save)?.let { stringResource(it) }
    return metaLine(word, wordsText(count))
}

@Composable
private fun SavedLine(words: String) = FactsText(
    words,
    Modifier.padding(horizontal = GhemotocSpace.large, vertical = GhemotocSpace.small),
    style = GhemotocText.meta.centered(),
    color = GhemotocTokens.colors.meta,
)

/** A tablet: the buttons in the middle with the words after them, on the next line when they don't fit. */
@Composable
private fun WideFoot(layout: WritingLayout, savedLine: String, buttons: @Composable () -> Unit) {
    FlowRow(
        Modifier.fillMaxWidth().padding(horizontal = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small, Alignment.CenterHorizontally),
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        Row(Modifier.formatGroup(layout), Arrangement.spacedBy(GhemotocSpace.small), Alignment.CenterVertically) { buttons() }
        SavedLine(savedLine)
    }
}

/** A phone: the buttons spread over the whole bar; they scroll sideways when large words need more. */
@Composable
private fun FormatBar(layout: WritingLayout, buttons: @Composable () -> Unit) {
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        Row(
            Modifier.horizontalScroll(rememberScrollState()).widthIn(min = maxWidth).formatGroup(layout),
            Arrangement.SpaceAround,
            Alignment.CenterVertically,
        ) { buttons() }
    }
}

/** One group with one name for screen readers. */
@Composable
private fun Modifier.formatGroup(layout: WritingLayout): Modifier {
    val label = stringResource(
        when (layout) {
            WritingLayout.Prose -> Res.string.editor__toolbar__label
            WritingLayout.Play -> Res.string.editor__play__toolbarLabel
            WritingLayout.Poem -> Res.string.editor__poem__toolbarLabel
        },
    )
    return semantics {
        contentDescription = label
        isTraversalGroup = true
    }
}

/** The buttons of the layout. */
@Composable
private fun FormatButtons(place: ChapterPlace, page: ChapterEditorState, tools: EditorTools, onAddPicture: (() -> Unit)?) =
    when (page.layout) {
        WritingLayout.Prose -> ProseButtons(page, tools, onAddPicture)
        WritingLayout.Play -> PlayButtons(page)
        WritingLayout.Poem -> PoemButtons(place, page, tools)
    }

/** Bold, italic, list, link, footnote, scene break and picture (board X23). */
@Composable
private fun ProseButtons(page: ChapterEditorState, tools: EditorTools, onAddPicture: (() -> Unit)?) {
    SwitchButton(Res.string.editor__toolbar__bold, page.isOn(Emphasis.Bold), { page.toggle(Emphasis.Bold) }) { ButtonSign(BOLD_SIGN) }
    ItalicButton(page)
    SwitchButton(Res.string.editor__toolbar__list, page.isInList, page::toggleList) { ButtonIcon(GhemotocIcons.List) }
    SwitchButton(Res.string.editor__toolbar__link, page.linkHere != null, { tools.open(EditorWindow.Link(page.linkHere), page) }) {
        ButtonIcon(GhemotocIcons.Link)
    }
    PressButton(Res.string.editor__toolbar__footnote, { tools.openFootnote(page) }) {
        ButtonIcon(GhemotocIcons.Footnote)
    }
    PressButton(Res.string.editor__insert__sceneBreak, page::addSceneBreak) { ButtonWord(SCENE_BREAK) }
    if (onAddPicture != null) PressButton(Res.string.editor__pictureDialog__heading, onAddPicture) { ButtonIcon(GhemotocIcons.Picture) }
}

@Composable
private fun ItalicButton(page: ChapterEditorState) =
    SwitchButton(Res.string.editor__toolbar__italic, page.isOn(Emphasis.Italic), { page.toggle(Emphasis.Italic) }) {
        ButtonSign(ITALIC_SIGN, isItalic = true)
    }

/** What the paragraph at the cursor is: a scene, a name, a line or a direction (board D14). */
@Composable
private fun PlayButtons(page: ChapterEditorState) {
    val kind = page.playKind
    PlayButton(Res.string.editor__play__blocks__act, Res.string.editor__play__blocksShort__act, kind.isHeading) {
        // Pressed once an act, pressed again a scene, as on the website.
        page.setPlayKind(if (kind == ParagraphKind.Heading) ParagraphKind.SmallHeading else ParagraphKind.Heading)
    }
    PlayButton(Res.string.editor__play__blocks__name, Res.string.editor__play__blocksShort__name, kind == ParagraphKind.Name) {
        page.setPlayKind(ParagraphKind.Name)
    }
    PlayButton(Res.string.editor__play__blocks__line, Res.string.editor__play__blocksShort__line, kind == ParagraphKind.Line) {
        page.setPlayKind(ParagraphKind.Line)
    }
    PlayButton(
        Res.string.editor__play__blocks__direction,
        Res.string.editor__play__blocksShort__direction,
        kind == ParagraphKind.Direction,
    ) { page.setPlayKind(ParagraphKind.Direction) }
}

/** @param name the full name, read out. @param word the short one on the button. */
@Composable
private fun PlayButton(name: StringResource, word: StringResource, isOn: Boolean, onPress: () -> Unit) =
    SwitchButton(name, isOn, onPress, Role.RadioButton) { ButtonWord(stringResource(word)) }

/** Italic, outdent, indent, stanza break and center (board D15). */
@Composable
private fun PoemButtons(place: ChapterPlace, page: ChapterEditorState, tools: EditorTools) {
    val isCentered = place.poemAlignment == POEM_CENTRED
    ItalicButton(page)
    PressButton(Res.string.editor__toolbar__outdent, { page.indent(isFurtherIn = false) }) { ButtonIcon(GhemotocIcons.OutdentLine) }
    PressButton(Res.string.editor__toolbar__indent, { page.indent(isFurtherIn = true) }) { ButtonIcon(GhemotocIcons.IndentLine) }
    PressButton(Res.string.editor__toolbar__stanza, page::addStanzaBreak) { ButtonWord(stringResource(Res.string.appWrite__format__stanza)) }
    SwitchButton(Res.string.editor__toolbar__alignCentre, isCentered, { tools.setAlignment(if (isCentered) POEM_LEFT else POEM_CENTRED) }) {
        ButtonIcon(GhemotocIcons.CenterLines)
    }
}

/** The names of the play over the bar; a tap puts one in the text and goes on to the line (board D14). */
@Composable
private fun CastChips(place: ChapterPlace, page: ChapterEditorState, tools: EditorTools) {
    val cast = place.cast.map { it.name }
    val typed = page.typedName
    val newName = newNameIn(cast, typed)
    val label = stringResource(Res.string.editor__play__nameBar__label)
    val add = if (newName == null) {
        stringResource(Res.string.editor__play__cast__add)
    } else {
        stringResource(Res.string.editor__play__suggestions__add, newName)
    }
    Row(
        Modifier.fillMaxWidth()
            .background(GhemotocTokens.colors.editorPaper)
            .horizontalScroll(rememberScrollState())
            .padding(horizontal = GhemotocSpace.large)
            .semantics {
                contentDescription = label
                isTraversalGroup = true
            },
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        // As wide as its words: on a line without an end, a chip would shrink to one letter.
        val ownWidth = Modifier.width(IntrinsicSize.Max)
        namesToOffer(cast, typed).forEach { name -> Box(ownWidth) { LinkChip(name, { page.putName(name) }) } }
        Box(ownWidth) {
            AddChip(stringResource(Res.string.editor__play__nameBar__add), add) {
                tools.open(EditorWindow.Character(member = null, name = newName.orEmpty(), goesToCast = false), page)
            }
        }
    }
}
