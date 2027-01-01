/*
 * Translates a chapter, each paragraph under the original's (S1-E16-40; board D09).
 * Who calls it: RouteScreen, for AppRoute.TranslateChapter.
 * What it calls next: the editor's own frame (ChapterEditorScreen.kt) for the bar, the saving, the
 * Publish window and the buttons at the foot; TranslationSheet for the typing.
 *
 * On a wide window the original stands beside the field instead of over it.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.compose.foundation.focusGroup
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.Constraints
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.SaveState
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.TranslationSource
import tech.ghemotoc.ui.components.FieldFrame
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.reader.ReaderSkeleton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__languages__emptyParagraphs
import tech.ghemotoc.ui.resources.appWrite__languages__paragraphField
import tech.ghemotoc.ui.resources.appWrite__languages__paragraphs
import tech.ghemotoc.ui.resources.editor__bodyLabel
import tech.ghemotoc.ui.resources.storyLanguages__editor__chapterTitle
import tech.ghemotoc.ui.resources.storyLanguages__editor__noParagraphs
import tech.ghemotoc.ui.resources.storyLanguages__editor__outcomes__empty
import tech.ghemotoc.ui.resources.storyLanguages__page__heading
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.ChapterEditorState
import tech.ghemotoc.ui.write.ChapterEditorViewModel
import tech.ghemotoc.ui.write.EditorColumn
import tech.ghemotoc.ui.write.EditorMenu
import tech.ghemotoc.ui.write.EditorMenuLine
import tech.ghemotoc.ui.write.EditorPageParts
import tech.ghemotoc.ui.write.EditorShell
import tech.ghemotoc.ui.write.EditorTools
import tech.ghemotoc.ui.write.MarkdownText
import tech.ghemotoc.ui.write.OpenSheet
import tech.ghemotoc.ui.write.PageParts
import tech.ghemotoc.ui.write.TitleField
import tech.ghemotoc.ui.write.saveWord

/** The page. @param code the translated chapter, one of the member's own. */
@Composable
fun TranslateChapterScreen(code: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "translate-$code") { TranslateChapterModel(backend, code) }
    val source by model.loader.state.collectAsStateWithLifecycle()
    EditorShell(code, modifier) { sheet, editor ->
        when (val original = source) {
            is ScreenState.Ready -> TranslationBody(sheet, original.value, model, editor)
            is ScreenState.Problem -> WithoutOriginal { CouldNotLoad(original.problem, failedTries = 0, model.loader::tryAgain) }
            else -> WithoutOriginal { LoadingPlaceholder(stringResource(Res.string.editor__bodyLabel)) { ReaderSkeleton() } }
        }
    }
}

/** The bar alone while the original is on its way, or couldn't be read. */
@Composable
private fun WithoutOriginal(content: @Composable () -> Unit) {
    ScreenTopBar(background = GhemotocTokens.colors.editorPaper)
    PageSection { content() }
}

/** The original and the fields. */
@Composable
private fun TranslationBody(
    sheet: ChapterSheet.Open,
    source: TranslationSource,
    model: TranslateChapterModel,
    editor: ChapterEditorViewModel,
) {
    val page = model.pageFor(sheet, source, editor.saver)
    var asksForWords by rememberSaveable { mutableStateOf(false) }
    val parts = EditorPageParts(
        active = page.active,
        canPublish = {
            // Otherwise readers would get the original's words under another language's name.
            asksForWords = page.translated == 0
            !asksForWords
        },
        menu = { EditorMenu(translationMenu(sheet, source)) },
        savedLine = { savedTranslation(page, sheet.save, source.languageCode) },
        hasLineOverFoot = true,
    ) { modifier, note ->
        EditorColumn(modifier, isWide = hasSideMenu(windowSize())) { style ->
            note()
            if (asksForWords && page.translated == 0) {
                ProblemLine(stringResource(Res.string.storyLanguages__editor__outcomes__empty))
            }
            TranslatedChapter(page, source, editor.tools, style)
        }
    }
    OpenSheet(sheet, editor, onChanged = {}, parts)
}

/** The languages of the story, and the chapter's earlier versions. */
private fun translationMenu(sheet: ChapterSheet.Open, source: TranslationSource): List<EditorMenuLine> = listOf(
    EditorMenuLine(Res.string.storyLanguages__page__heading, AppRoute.StoryLanguages(source.original.storySlug)),
    EditorMenuLine.history(sheet.place),
)

/** "Saved · Romanian · 2 of 4 paragraphs". */
@Composable
private fun savedTranslation(page: TranslationSheet, save: SaveState, languageCode: String): String {
    val total = page.paragraphs.size
    return metaLine(
        saveWord(save)?.let { stringResource(it) },
        languageNameHere(languageCode),
        pluralStringResource(Res.plurals.appWrite__languages__paragraphs, total, page.translated, total),
    )
}

/** The title and the paragraphs. */
@Composable
private fun TranslatedChapter(page: TranslationSheet, source: TranslationSource, tools: EditorTools, style: TextStyle) {
    val language = languageNameHere(source.languageCode)
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (source.original.title.isNotBlank()) {
            Text(source.original.title, style = originalStyle(style, source), color = GhemotocTokens.colors.meta)
        }
        TitleField(page.title, stringResource(Res.string.storyLanguages__editor__chapterTitle, language), page::typeTitle, source.languageCode)
    }
    if (page.paragraphs.isEmpty()) {
        HintLine(stringResource(Res.string.storyLanguages__editor__noParagraphs))
    } else {
        HintLine(stringResource(Res.string.appWrite__languages__emptyParagraphs))
    }
    page.paragraphs.forEachIndexed { place, paragraph ->
        // The fields have no label to see, so each one is read out by its place.
        val name = stringResource(Res.string.appWrite__languages__paragraphField, place + 1, page.paragraphs.size)
        ParagraphPair(
            original = { MarkdownText(paragraph.original, page.layout, paragraph.notesBefore, originalStyle(style, source), GhemotocTokens.colors.meta) },
            field = paragraph.field?.let { field -> { TranslationField(page, field, tools, name, style.inLanguage(source.languageCode)) } },
        )
    }
}

/** The original's words, read out in their own language. */
private fun originalStyle(style: TextStyle, source: TranslationSource): TextStyle = style.inLanguage(source.original.languageCode)

/** The original over its field, or beside it where there is room. @param field null for something the app only shows. */
@Composable
private fun ParagraphPair(original: @Composable () -> Unit, field: (@Composable () -> Unit)?) {
    if (field != null && hasSideMenu(windowSize())) {
        SideBySide(original, field)
    } else {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            original()
            field?.invoke()
        }
    }
}

/** The original at the left and its field at the right, at least as tall, so the two sides stay level. */
@Composable
private fun SideBySide(original: @Composable () -> Unit, field: @Composable () -> Unit) {
    val gap = GhemotocSpace.large
    Layout(
        content = {
            Column { original() }
            Box(propagateMinConstraints = true) { field() }
        },
        Modifier.fillMaxWidth(),
    ) { parts, room ->
        val half = (room.maxWidth - gap.roundToPx()) / 2
        val left = parts[0].measure(Constraints.fixedWidth(half))
        val right = parts[1].measure(Constraints(minWidth = half, maxWidth = half, minHeight = left.height))
        layout(room.maxWidth, maxOf(left.height, right.height)) {
            left.placeRelative(0, 0)
            right.placeRelative(room.maxWidth - half, 0)
        }
    }
}

/** Where one paragraph is translated. */
@Composable
private fun TranslationField(page: TranslationSheet, field: ChapterEditorState, tools: EditorTools, name: String, style: TextStyle) {
    var isFocused by remember { mutableStateOf(false) }
    val words = remember { FocusRequester() }
    Box(
        Modifier
            .onFocusChanged {
                isFocused = it.hasFocus
                if (it.hasFocus) page.focus(field)
            }
            .focusRequester(words)
            .focusGroup()
            // A field as tall as its paragraph has room under its words; a tap there starts the typing too.
            .pointerInput(words) { detectTapGestures { words.requestFocus() } },
        propagateMinConstraints = true,
    ) {
        FieldFrame(hasProblem = false, isFocused, startsAtTop = true) {
            Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(GhemotocSpace.medium)) { PageParts(field, tools, style, name, prompt = null) }
        }
    }
}
