/*
 * The chapter editor (S1-E16-13; boards D05, X23 and X50 of 23 Dec 2026).
 * Who calls it: WritePanes.kt, beside the stories on a wide window and alone on a phone. The page
 * where a chapter is translated (TranslateChapterScreen, S1-E16-40) uses the same frame: EditorShell
 * and OpenSheet, with its own parts.
 * What it calls next: ChapterEditorViewModel, which types into a ChapterSaver; EditorPaper for the
 * page, EditorFoot under it, EditorWindows, PublishWindow, and CompareVersions after a change on
 * another device.
 *
 * There is no Save button: the text saves by itself and the foot of the page says where it is safe.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.POEM_CENTRED
import tech.ghemotoc.data.PublishStep
import tech.ghemotoc.data.PublishingPage
import tech.ghemotoc.data.SaveState
import tech.ghemotoc.data.isFieldLayout
import tech.ghemotoc.ui.components.BarMainButton
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.hasRoomForColumn
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.history.versionDate
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.ownstory.LeaveWhenDeleted
import tech.ghemotoc.ui.ownstory.StorySettings
import tech.ghemotoc.ui.pictures.rememberPicturePicker
import tech.ghemotoc.ui.reader.ReaderSkeleton
import tech.ghemotoc.ui.recipes.LayoutChapterPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__note__conflictTitle
import tech.ghemotoc.ui.resources.appWrite__openEditor
import tech.ghemotoc.ui.resources.appWrite__poems
import tech.ghemotoc.ui.resources.appWrite__websiteLayout
import tech.ghemotoc.ui.resources.appWrite__websitePart
import tech.ghemotoc.ui.resources.atlas__paper__label
import tech.ghemotoc.ui.resources.editor__bodyLabel
import tech.ghemotoc.ui.resources.editor__conflict__compare
import tech.ghemotoc.ui.resources.editor__history__button
import tech.ghemotoc.ui.resources.editor__history__restoredNotice
import tech.ghemotoc.ui.resources.editor__kind__label
import tech.ghemotoc.ui.resources.editor__layout__label
import tech.ghemotoc.ui.resources.editor__play__cast__heading
import tech.ghemotoc.ui.resources.writing__storyCard__chapters
import tech.ghemotoc.ui.resources.writing__storyCard__settings
import tech.ghemotoc.ui.resources.writingTimer__button
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The editor.
 *
 * @param code the chapter.
 * @param modifier size and padding from the frame.
 * @param onChanged the chapter was published, scheduled or taken back, so a list beside it is old.
 */
@Composable
fun ChapterEditorScreen(code: String, modifier: Modifier = Modifier, onChanged: () -> Unit = {}) =
    EditorShell(code, modifier, hasFields = true) { sheet, model ->
        // Beside the list another story takes the place of a deleted one.
        if (!hasRoomForColumn()) LeaveWhenDeleted(sheet.place.storySlug)
        if (isFieldLayout(sheet.place.layout)) {
            LayoutChapterPage(sheet, model, onChanged)
        } else {
            TextChapterPage(sheet, model, onChanged)
        }
    }

/** Prose, a play or a poem: one text to type in. */
@Composable
private fun TextChapterPage(sheet: ChapterSheet.Open, model: ChapterEditorViewModel, onChanged: () -> Unit) {
    val page = model.pageFor(sheet)
    val pickPicture = rememberPicturePicker { photo -> model.tools.picked(photo, replaced = null, page) }
    val parts = EditorPageParts(
        active = page,
        menu = { EditorMenu(chapterMenu(sheet.place, page, model.tools)) },
        savedLine = { savedWords(page, sheet.save) },
        onAddPicture = { if (model.tools.canAddPicture(page)) pickPicture() },
        countWords = { wordCount(page.body) },
    ) { room, note -> EditorPaper(page, model.tools, room, isCentered = sheet.place.isCenteredPoem, note) }
    OpenSheet(sheet, model, onChanged, parts)
}

/**
 * Opens a chapter for writing and saves it until the screen closes.
 *
 * @param hasFields true where a recipe and a how-to have a page; elsewhere they open on the website.
 * @param content the page once the chapter is here; a layout the app can't write opens the website instead.
 */
@Composable
internal fun EditorShell(
    code: String,
    modifier: Modifier,
    hasFields: Boolean = false,
    content: @Composable (ChapterSheet.Open, ChapterEditorViewModel) -> Unit,
) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "write-$code") {
        ChapterEditorViewModel(backend.writingDesk, backend.chapterPictures, code, backend.memberMinutes::touched)
    }
    val sheet by model.saver.sheet.collectAsStateWithLifecycle()
    // The phone may stop an app in the background without asking, so the text goes out at once.
    LifecycleResumeEffect(model) { onPauseOrDispose { model.saver.saveNow() } }
    val paper = GhemotocTokens.colors.editorPaper
    Column(modifier.fillMaxSize().background(paper)) {
        StatusBarStrip(paper)
        when (val open = sheet) {
            is ChapterSheet.Open -> if (isWrittenHere(open.place, hasFields)) content(open, model) else WebsiteLayoutPage(open.place)
            else -> {
                ScreenTopBar(background = paper)
                UnopenedSheet(open, model.saver::tryAgain)
            }
        }
    }
}

/** Being read, or why it can't be. */
@Composable
private fun UnopenedSheet(sheet: ChapterSheet, onTryAgain: () -> Unit) {
    PageSection {
        val problem = (sheet as? ChapterSheet.Problem)?.problem
        if (problem == null) {
            LoadingPlaceholder(stringResource(Res.string.editor__bodyLabel)) { ReaderSkeleton() }
        } else {
            CouldNotLoad(problem, failedTries = 0, onTryAgain)
        }
    }
}

/** A chapter only the website's editor can change without losing something. */
@Composable
internal fun WebsiteLayoutPage(place: ChapterPlace) {
    val browser = LocalUriHandler.current
    ScreenTopBar(title = placeNameOf(place), background = GhemotocTokens.colors.editorPaper)
    StartPage {
        // A recipe the app can't show whole has something newer in it; a translated one has no page here yet.
        val words = if (place.needsWebsite) Res.string.appWrite__websitePart else Res.string.appWrite__websiteLayout
        StartMessage(stringResource(words, GhemotocBrand.siteDomain)) {
            ButtonGroup {
                MainButton(
                    stringResource(Res.string.appWrite__openEditor),
                    onClick = { browser.openUri(WriterPages.chapter(place.storySlug, place.code)) },
                )
            }
        }
    }
}

/**
 * What one kind of page puts in the editor's frame.
 *
 * @property active the field the buttons at the foot work on, or null when there is none.
 * @property canPublish asked when Publish is pressed; false keeps the window closed.
 * @property menu the three dots of the bar.
 * @property savedLine the line at the foot while nobody types.
 * @property onAddPicture opens the photos, or null where the page takes no new picture.
 * @property hasLineOverFoot a thin line over the foot, for a page of fields.
 * @property countWords the words on the page now, for the writing timer; null where it counts none.
 * @property paper the page, with the notes that stand over its title.
 */
internal class EditorPageParts(
    val active: ChapterEditorState?,
    val canPublish: () -> Boolean = { true },
    val menu: @Composable () -> Unit,
    val savedLine: @Composable () -> String,
    val onAddPicture: (() -> Unit)? = null,
    val hasLineOverFoot: Boolean = false,
    val countWords: (() -> Int)? = null,
    val paper: @Composable (Modifier, note: @Composable () -> Unit) -> Unit,
)

/** The bar, what needs the writer, the page and its foot, and the windows over them. */
@Composable
internal fun OpenSheet(sheet: ChapterSheet.Open, model: ChapterEditorViewModel, onChanged: () -> Unit, parts: EditorPageParts) {
    val conflict = sheet.save as? SaveState.Conflict
    val standing by model.publisher.page.collectAsStateWithLifecycle()
    val chapter = (standing as? PublishingPage.Open)?.chapter
    var isComparing by rememberSaveable { mutableStateOf(false) }
    var isPublishing by rememberSaveable { mutableStateOf(false) }
    StopWritingWithKeyboard()
    CountTimedWords(sheet.place.storySlug, sheet.place.code, parts.countWords)
    Column(Modifier.fillMaxSize()) {
        ScreenTopBar(title = placeNameOf(sheet.place), background = GhemotocTokens.colors.editorPaper) {
            // Two texts are waiting for a choice, so there is nothing sure to publish yet.
            if (conflict == null) {
                PublishButton(chapter?.stage) {
                    if (parts.canPublish()) {
                        model.openPublishing()
                        isPublishing = true
                    }
                }
            }
            parts.menu()
        }
        TimerRow(LocalGhemotocBackend.current.writingDesk.timer)
        // The buttons at the foot count as part of the page, so a press on one doesn't hide them.
        Column(Modifier.weight(1f).onFocusChanged { model.tools.isWriting = it.hasFocus }) {
            parts.paper(Modifier.weight(1f)) {
                SaveNote(sheet.save, onCompare = { isComparing = true })
                sheet.broughtBack?.let { StandingLine(stringResource(Res.string.editor__history__restoredNotice, versionDate(it))) }
                lineOverTitle(chapter, sheet.place.isPublished)?.let { StandingLine(it) }
            }
            EditorNoticeLine(model.tools)
            EditorFoot(sheet.place, model.tools, parts)
        }
    }
    EditorWindows(sheet.place, parts.active, model.tools, onKindChanged = onChanged)
    if (isComparing && conflict != null) {
        CompareVersions(sheet, conflict, model.saver, onClose = { isComparing = false })
    }
    if (isPublishing && conflict == null) EditorPublishWindow(sheet.place, standing, model, onChanged) { isPublishing = false }
    // Once a version is picked, the next conflict starts with the writer's own tap again.
    LaunchedEffect(conflict == null) { if (conflict == null) isComparing = false }
}

private val ChapterPlace.isCenteredPoem: Boolean
    get() = layout == WritingLayout.Poem.code && poemAlignment == POEM_CENTRED

/** Publish, Schedule or Update; the title beside it is cut first. */
@Composable
private fun PublishButton(stage: ChapterStage?, onOpen: () -> Unit) =
    BarMainButton(stringResource(publishWord(stage)), onOpen)

/** "Scheduled for …" or "Published …"; read out when it changes. */
@Composable
private fun StandingLine(text: String) = HintLine(text, Modifier.semantics { liveRegion = LiveRegionMode.Polite })

/** The Publish window over this chapter; it stays open for the last-chapter switch, which saves at once. */
@Composable
private fun EditorPublishWindow(
    place: ChapterPlace,
    page: PublishingPage,
    model: ChapterEditorViewModel,
    onChanged: () -> Unit,
    onClose: () -> Unit,
) {
    val actions = PublishActions(
        run = { step ->
            model.publish(step) {
                onChanged()
                if (step !is PublishStep.MarkLast) onClose()
            }
        },
        saveDraft = {
            model.saver.saveNow()
            onClose()
        },
        tryAgain = model::readStanding,
    )
    PublishWindow(place, page, actions, onClose)
}

/**
 * Takes the cursor out of the text when the keyboard on the screen closes, so the foot shows the
 * word count again. A keyboard of its own, as on an iPad, never closes, so there the cursor stays.
 */
@Composable
private fun StopWritingWithKeyboard() {
    val focus = LocalFocusManager.current
    val isKeyboardOpen = WindowInsets.ime.getBottom(LocalDensity.current) > 0
    var wasOpen by remember { mutableStateOf(false) }
    LaunchedEffect(isKeyboardOpen) {
        if (wasOpen && !isKeyboardOpen) focus.clearFocus()
        wasOpen = isKeyboardOpen
    }
}

/** A line of the editor's menu. @property onPick what it does. */
internal class EditorMenuLine(val name: StringResource, val onPick: (AppNavigator) -> Unit) {
    constructor(name: StringResource, route: AppRoute) : this(name, { navigator -> navigator.open(route) })

    companion object {
        /** The earlier versions of the chapter at [place]. */
        fun history(place: ChapterPlace) = EditorMenuLine(Res.string.editor__history__button, AppRoute.ChapterHistory(place.code))
    }
}

/**
 * The layout, the kind and the cast; the story's chapters, where a tap on the story opens its text
 * instead; the chapter's plan, the earlier versions, the writing timer and the story's settings.
 *
 * @param page the text, or null for a page of fields.
 */
@Composable
internal fun chapterMenu(place: ChapterPlace, page: ChapterEditorState?, tools: EditorTools): List<EditorMenuLine> {
    val parts = if (place.layout == WritingLayout.Poem.code) Res.string.appWrite__poems else Res.string.writing__storyCard__chapters
    return listOfNotNull(
        EditorMenuLine(Res.string.editor__layout__label) { tools.open(EditorWindow.Layout, page) },
        // A translation follows the kind of its original.
        EditorMenuLine(Res.string.editor__kind__label) { tools.open(EditorWindow.Kind, page) }.takeIf { !place.isTranslation },
        EditorMenuLine(Res.string.editor__play__cast__heading) { tools.open(EditorWindow.Cast, page) }
            .takeIf { page?.layout == WritingLayout.Play },
        EditorMenuLine(Res.string.atlas__paper__label) { tools.open(EditorWindow.Plan, page) },
        EditorMenuLine(parts, AppRoute.StoryChapters(place.storySlug)).takeIf { hasRoomForColumn() },
        EditorMenuLine.history(place),
        // While it runs, its row stands over the text with its own buttons.
        EditorMenuLine(Res.string.writingTimer__button) { tools.open(EditorWindow.Timer, page) }.takeIf { !isTimerCounting() },
        EditorMenuLine(Res.string.writing__storyCard__settings, AppRoute.StorySettings(place.storySlug)),
    )
}

/** The three dots, with [lines] behind them. */
@Composable
internal fun EditorMenu(lines: List<EditorMenuLine>) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    val navigator = LocalAppNavigator.current
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            lines.forEach { line -> MenuLine(stringResource(line.name), close) { line.onPick(navigator) } }
        }
    }
}

/** Why the text isn't in the account, in a box over the title; read out when it appears. */
@Composable
private fun SaveNote(state: SaveState, onCompare: () -> Unit) {
    val words = saveNote(state) ?: return
    val colors = GhemotocTokens.colors
    Column(
        Modifier.fillMaxWidth()
            .background(colors.surfaceBox, RoundedCornerShape(GhemotocRadii.card))
            .padding(horizontal = GhemotocSpace.cardInside, vertical = GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        if (state is SaveState.Conflict) {
            Text(
                stringResource(Res.string.appWrite__note__conflictTitle),
                Modifier.semantics { heading() },
                style = GhemotocText.titleBox.centered(),
                color = colors.onCard,
            )
        }
        Text(
            words,
            Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            style = GhemotocText.meta.centered(),
            color = colors.onCard,
        )
        if (state is SaveState.Conflict) {
            MainButton(stringResource(Res.string.editor__conflict__compare), onCompare, isSmall = true)
        }
    }
}
