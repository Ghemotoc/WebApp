/*
 * The page the writer types on: the title, the text with its pictures, and the footnotes under it
 * (S1-E16-13, S1-E16-43; boards D05, X23, D14, D15 and D25e).
 * Who calls it: ChapterEditorScreen; TranslateChapterScreen for its parts.
 * What it calls next: ChapterEditorState for each key, EditorLook for how the text is drawn,
 * EditorPicture for a picture, and EditorTools for the window of a footnote.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEvent
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.isCtrlPressed
import androidx.compose.ui.input.key.isMetaPressed
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.byItsLetters
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.ownstory.part
import tech.ghemotoc.ui.reading.readingColumn
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__websitePart
import tech.ghemotoc.ui.resources.editor__bodyLabel
import tech.ghemotoc.ui.resources.editor__bodyPlaceholder
import tech.ghemotoc.ui.resources.editor__footnote__editLabel
import tech.ghemotoc.ui.resources.editor__footnote__notesHeading
import tech.ghemotoc.ui.resources.editor__titleLabel
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.whileTyping

/**
 * The page.
 *
 * @param isCentered true for a poem whose lines stand in the middle.
 * @param note what needs the writer, over the title, and where the chapter stands.
 */
@Composable
internal fun EditorPaper(
    page: ChapterEditorState,
    tools: EditorTools,
    modifier: Modifier = Modifier,
    isCentered: Boolean = false,
    note: @Composable () -> Unit,
) = EditorColumn(modifier) { reading ->
    val style = if (isCentered) reading.copy(textAlign = TextAlign.Center) else reading
    note()
    TitleField(page.title, stringResource(Res.string.editor__titleLabel), page::typeTitle)
    PageParts(page, tools, style, stringResource(Res.string.editor__bodyLabel), stringResource(Res.string.editor__bodyPlaceholder))
    NotesList(page, tools)
}

/**
 * The scrolling column a chapter is written in.
 *
 * @param isWide twice as wide, for a page with two texts side by side.
 * @param margin at both sides; a page of fields has the margin of other forms.
 * @param scroll where the page is scrolled to, for a page that moves by itself.
 * @param content gets the font and size the member reads in, so long texts are as easy on the eyes
 *   here. The text starts at the side its first letter asks for.
 */
@Composable
internal fun EditorColumn(
    modifier: Modifier,
    isWide: Boolean = false,
    scroll: ScrollState = rememberScrollState(),
    margin: Dp = GhemotocSpace.readerMargin,
    content: @Composable (TextStyle) -> Unit,
) {
    val reading by LocalGhemotocBackend.current.readingSettings.state.collectAsStateWithLifecycle()
    val colors = GhemotocTokens.colors
    val columns = if (isWide) 2 else 1
    Box(
        modifier.fillMaxWidth()
            .background(colors.editorPaper)
            .verticalScroll(scroll)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)),
        contentAlignment = Alignment.TopCenter,
    ) {
        Column(
            Modifier.widthIn(max = readingColumn(reading.settings) * columns + margin * 2).fillMaxWidth()
                .padding(horizontal = margin)
                .padding(top = GhemotocSpace.small, bottom = GhemotocSpace.belowTyping),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        ) { content(readingTextStyle(reading.settings, windowSize()).byItsLetters().copy(color = colors.storyInk)) }
    }
}

/**
 * The text fields of [page], and what the app only shows between them.
 *
 * @param label the name of a field for screen readers.
 * @param prompt the grey words of an empty page, or null.
 */
@Composable
internal fun PageParts(page: ChapterEditorState, tools: EditorTools, style: TextStyle, label: String, prompt: String?) {
    val returns = remember(page) { SeenReturns(page.returns) }
    val lastField = page.parts.last()
    val isEmpty = page.body.isBlank()
    page.parts.forEach { part ->
        when (part) {
            is EditorPart.Field -> BodyField(page, part, style, returns, FieldWords(label, prompt.takeIf { isEmpty && part === lastField }))
            is EditorPart.Picture -> EditorPicture(part, page, tools)
            is EditorPart.Kept -> KeptPart(part.markdown, style)
        }
    }
}

/** The footnotes as readers find them, at the end; a tap opens one. */
@Composable
private fun NotesList(page: ChapterEditorState, tools: EditorTools) {
    val notes = page.notes
    if (notes.isEmpty()) return
    SettingsGroup(stringResource(Res.string.editor__footnote__notesHeading), modifier = Modifier.padding(top = GhemotocSpace.section)) {
        notes.forEach { spot ->
            row {
                val edit = stringResource(Res.string.editor__footnote__editLabel, spot.number)
                ListRow(
                    spot.words,
                    line = null,
                    look = RowLook(GhemotocText.body, GhemotocTokens.colors.body, GhemotocText.meta),
                    onOpen = null,
                    modifier = Modifier.clickable(onClickLabel = edit, role = Role.Button) {
                        tools.open(EditorWindow.Footnote(spot, spot.number), page)
                    },
                    before = { Text("${spot.number}", style = GhemotocText.label, color = GhemotocTokens.colors.heading) },
                )
            }
        }
    }
}

/** How often the cursor has already been brought back, so turning the phone doesn't open the keyboard. */
private class SeenReturns(var count: Int)

/** The title, in the page's heading style. @param languageCode the language it is in, when it isn't the app's. */
@Composable
internal fun TitleField(title: String, label: String, onType: (String) -> Unit, languageCode: String? = null) {
    val colors = GhemotocTokens.colors
    val style = GhemotocText.titlePage.byItsLetters().inLanguage(languageCode)
    BasicTextField(
        value = title,
        onValueChange = onType,
        modifier = Modifier.fillMaxWidth().semantics { contentDescription = label },
        textStyle = style.whileTyping().copy(color = colors.heading),
        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Next),
        cursorBrush = SolidColor(colors.link),
        decorationBox = { field -> WithPrompt(label.takeIf { title.isEmpty() }, style, field) },
    )
}

/** The words of a field. @property label its name for screen readers. @property prompt the gray words while it is empty. */
private class FieldWords(val label: String, val prompt: String?)

/** One stretch of the text. */
@Composable
private fun BodyField(page: ChapterEditorState, part: EditorPart.Field, style: TextStyle, returns: SeenReturns, words: FieldWords) {
    val colors = GhemotocTokens.colors
    val ink = editorInk(style.fontSize)
    val firstNote = page.firstNoteOf(part)
    val look = remember(part.text, ink, firstNote) { EditorLook(part.text, page.layout, ink, firstNote) }
    val focus = remember { FocusRequester() }
    val keyboard = LocalSoftwareKeyboardController.current
    // A window closed over the page: the writer goes on where they were.
    LaunchedEffect(page.returns, page.active === part) {
        if (page.active !== part || page.returns == returns.count) return@LaunchedEffect
        returns.count = page.returns
        focus.requestFocus()
        keyboard?.show()
    }
    BasicTextField(
        value = part.value,
        onValueChange = { page.type(part, it) },
        modifier = Modifier.fillMaxWidth()
            .focusRequester(focus)
            .onFocusChanged { if (it.isFocused) page.focus(part) }
            .onPreviewKeyEvent { event -> takesShortcut(event, page) }
            .semantics { contentDescription = words.label },
        textStyle = style,
        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
        visualTransformation = look,
        cursorBrush = SolidColor(colors.link),
        decorationBox = { field -> WithPrompt(words.prompt, style, field) },
    )
}

/** Ctrl+B and Ctrl+I, or Command on an iPad's keyboard. @return whether the press was one of them. */
private fun takesShortcut(event: KeyEvent, page: ChapterEditorState): Boolean {
    val isCommand = event.isCtrlPressed || event.isMetaPressed
    val emphasis = when (event.key) {
        Key.B -> Emphasis.Bold
        Key.I -> Emphasis.Italic
        else -> null
    }
    if (!isCommand || emphasis == null) return false
    // Letting go of the key counts as handled too, so nothing else reacts to half of the shortcut.
    if (event.type == KeyEventType.KeyDown) page.toggle(emphasis)
    return true
}

/** The grey words in an empty field; the field's own name is read out, so these aren't. */
@Composable
private fun WithPrompt(prompt: String?, style: TextStyle, field: @Composable () -> Unit) {
    // As wide as the page: a centered poem stands in its middle, not in the middle of its longest line.
    Box(propagateMinConstraints = true) {
        if (prompt != null) Text(prompt, Modifier.clearAndSetSemantics { }, style = style, color = GhemotocTokens.colors.meta)
        field()
    }
}

/** A list, a picture or anything else the app keeps as it is. */
@Composable
internal fun KeptPart(markdown: String, style: TextStyle) {
    val colors = GhemotocTokens.colors
    val lines = remember(markdown) { plainLinesOf(markdown) }
    Column(
        Modifier.fillMaxWidth()
            .background(colors.surfaceBox, RoundedCornerShape(GhemotocRadii.card))
            .padding(GhemotocSpace.cardInside)
            .semantics(mergeDescendants = true) { },
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        if (lines.isNotEmpty()) Text(lines, style = style)
        HintLine(stringResource(Res.string.appWrite__websitePart, GhemotocBrand.siteDomain))
    }
}
