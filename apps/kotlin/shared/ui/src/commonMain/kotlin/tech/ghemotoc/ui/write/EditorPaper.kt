/*
 * The page the writer types on: the title and the text (S1-E16-13; boards D05 and X23).
 * Who calls it: ChapterEditorScreen.
 * What it calls next: ChapterEditorState for each key; EditorLook for bold, italic and headings.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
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
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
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
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.max
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.reading.readingColumn
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__websitePart
import tech.ghemotoc.ui.resources.editor__bodyLabel
import tech.ghemotoc.ui.resources.editor__bodyPlaceholder
import tech.ghemotoc.ui.resources.editor__titleLabel
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The page.
 *
 * @param note what needs the writer, over the title, and where the chapter stands.
 */
@Composable
internal fun EditorPaper(page: ChapterEditorState, modifier: Modifier = Modifier, note: @Composable () -> Unit) {
    val reading by LocalGhemotocBackend.current.readingSettings.state.collectAsStateWithLifecycle()
    val colors = GhemotocTokens.colors
    // The font and size the member reads in, so long texts are as easy on the eyes here.
    val style = readingTextStyle(reading.settings, windowSize()).copy(color = colors.storyInk)
    Box(
        modifier.fillMaxWidth()
            .background(colors.editorPaper)
            .verticalScroll(rememberScrollState())
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)),
        contentAlignment = Alignment.TopCenter,
    ) {
        Column(
            Modifier.widthIn(max = readingColumn(reading.settings) + GhemotocSpace.readerMargin * 2).fillMaxWidth()
                .padding(horizontal = GhemotocSpace.readerMargin)
                .padding(top = GhemotocSpace.small, bottom = GhemotocSpace.belowTyping),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        ) {
            note()
            TitleField(page)
            val lastField = page.parts.last()
            val isEmpty = page.body.isBlank()
            page.parts.forEach { part ->
                when (part) {
                    is EditorPart.Field -> BodyField(page, part, style, hasPrompt = isEmpty && part === lastField)
                    is EditorPart.Kept -> KeptPart(part, style)
                }
            }
        }
    }
}

/** The title, in the page's heading style. */
@Composable
private fun TitleField(page: ChapterEditorState) {
    val label = stringResource(Res.string.editor__titleLabel)
    val colors = GhemotocTokens.colors
    val style = GhemotocText.titlePage
    BasicTextField(
        value = page.title,
        onValueChange = page::typeTitle,
        modifier = Modifier.fillMaxWidth().semantics { contentDescription = label },
        textStyle = style.copy(color = colors.heading),
        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Next),
        cursorBrush = SolidColor(colors.link),
        decorationBox = { field -> WithPrompt(label, page.title.isEmpty(), style, field) },
    )
}

/** One stretch of the text. */
@Composable
private fun BodyField(page: ChapterEditorState, part: EditorPart.Field, style: TextStyle, hasPrompt: Boolean) {
    val label = stringResource(Res.string.editor__bodyLabel)
    val colors = GhemotocTokens.colors
    val look = remember(part.text, style.fontSize, colors.link) { EditorLook(part.text, style.fontSize, colors.link) }
    BasicTextField(
        value = part.value,
        onValueChange = { page.type(part, it) },
        modifier = Modifier.fillMaxWidth()
            .onFocusChanged { if (it.isFocused) page.focus(part) }
            .onPreviewKeyEvent { event -> takesShortcut(event, page) }
            .semantics { contentDescription = label },
        textStyle = style,
        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
        visualTransformation = look,
        cursorBrush = SolidColor(colors.link),
        decorationBox = { field ->
            WithPrompt(stringResource(Res.string.editor__bodyPlaceholder), hasPrompt, style, field)
        },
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
private fun WithPrompt(prompt: String, isShown: Boolean, style: TextStyle, field: @Composable () -> Unit) {
    Box {
        if (isShown) Text(prompt, Modifier.clearAndSetSemantics { }, style = style, color = GhemotocTokens.colors.meta)
        field()
    }
}

/** A list, a picture or anything else the app keeps as it is. */
@Composable
private fun KeptPart(part: EditorPart.Kept, style: TextStyle) {
    val colors = GhemotocTokens.colors
    val lines = remember(part) { plainLinesOf(part.markdown) }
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
