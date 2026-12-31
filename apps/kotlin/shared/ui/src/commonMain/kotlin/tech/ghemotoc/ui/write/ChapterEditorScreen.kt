/*
 * The chapter editor (S1-E16-13; boards D05, X23 and X50 of 23 Dec 2026).
 * Who calls it: WritePanes.kt, beside the stories on a wide window and alone on a phone.
 * What it calls next: ChapterEditorViewModel, which types into a ChapterSaver; EditorPaper for the
 * page, EditorFoot under it, PublishWindow, and CompareVersions after a change on another device.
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
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.ChapterPlace
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.PublishStep
import tech.ghemotoc.data.PublishingPage
import tech.ghemotoc.data.SaveState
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
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.ownstory.LeaveWhenDeleted
import tech.ghemotoc.ui.reader.ReaderSkeleton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__note__conflictTitle
import tech.ghemotoc.ui.resources.appWrite__openEditor
import tech.ghemotoc.ui.resources.appWrite__poems
import tech.ghemotoc.ui.resources.appWrite__websiteLayout
import tech.ghemotoc.ui.resources.editor__bodyLabel
import tech.ghemotoc.ui.resources.editor__conflict__compare
import tech.ghemotoc.ui.resources.writing__storyCard__chapters
import tech.ghemotoc.ui.resources.writing__storyCard__settings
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
fun ChapterEditorScreen(code: String, modifier: Modifier = Modifier, onChanged: () -> Unit = {}) {
    val desk = LocalGhemotocBackend.current.writingDesk
    val model = viewModel(key = "write-$code") { ChapterEditorViewModel(desk, code) }
    val sheet by model.saver.sheet.collectAsStateWithLifecycle()
    // The phone may stop an app in the background without asking, so the text goes out at once.
    LifecycleResumeEffect(model) { onPauseOrDispose { model.saver.saveNow() } }
    val paper = GhemotocTokens.colors.editorPaper
    Column(modifier.fillMaxSize().background(paper)) {
        StatusBarStrip(paper)
        when (val open = sheet) {
            is ChapterSheet.Open ->
                if (isWrittenHere(open.place.layout)) OpenSheet(open, model, onChanged) else WebsiteLayoutPage(open.place)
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

/** A recipe or a how-to guide: made of fields, which the website's editor has. */
@Composable
private fun WebsiteLayoutPage(place: ChapterPlace) {
    val browser = LocalUriHandler.current
    ScreenTopBar(title = placeNameOf(place), background = GhemotocTokens.colors.editorPaper)
    StartPage {
        StartMessage(stringResource(Res.string.appWrite__websiteLayout, GhemotocBrand.siteDomain)) {
            ButtonGroup {
                MainButton(
                    stringResource(Res.string.appWrite__openEditor),
                    onClick = { browser.openUri(WriterPages.chapter(place.storySlug, place.code)) },
                )
            }
        }
    }
}

/** The bar, what needs the writer, the page and its foot, and the windows over them. */
@Composable
private fun OpenSheet(sheet: ChapterSheet.Open, model: ChapterEditorViewModel, onChanged: () -> Unit) {
    val page = model.pageFor(sheet)
    // Beside the list another story takes the place of a deleted one.
    if (!hasRoomForColumn()) LeaveWhenDeleted(sheet.place.storySlug)
    val conflict = sheet.save as? SaveState.Conflict
    val standing by model.publisher.page.collectAsStateWithLifecycle()
    val chapter = (standing as? PublishingPage.Open)?.chapter
    var isComparing by rememberSaveable { mutableStateOf(false) }
    var isPublishing by rememberSaveable { mutableStateOf(false) }
    var isWriting by remember { mutableStateOf(false) }
    StopWritingWithKeyboard()
    Column(Modifier.fillMaxSize()) {
        ScreenTopBar(title = placeNameOf(sheet.place), background = GhemotocTokens.colors.editorPaper) {
            // Two texts are waiting for a choice, so there is nothing sure to publish yet.
            if (conflict == null) {
                PublishButton(chapter?.stage) {
                    model.openPublishing()
                    isPublishing = true
                }
            }
            EditorMenu(sheet.place)
        }
        // The buttons at the foot count as part of the page, so a press on one doesn't hide them.
        Column(Modifier.weight(1f).onFocusChanged { isWriting = it.hasFocus }) {
            EditorPaper(page, Modifier.weight(1f)) {
                SaveNote(sheet.save, onCompare = { isComparing = true })
                lineOverTitle(chapter, sheet.place.isPublished)?.let { StandingLine(it) }
            }
            EditorFoot(page, sheet.save, isWriting)
        }
    }
    if (isComparing && conflict != null) {
        CompareVersions(sheet, conflict, model.saver, onClose = { isComparing = false })
    }
    if (isPublishing && conflict == null) EditorPublishWindow(sheet.place, standing, model, onChanged) { isPublishing = false }
    // Once a version is picked, the next conflict starts with the writer's own tap again.
    LaunchedEffect(conflict == null) { if (conflict == null) isComparing = false }
}

/** Publish, Schedule or Update; the title beside it is cut first. */
@Composable
private fun PublishButton(stage: ChapterStage?, onOpen: () -> Unit) =
    MainButton(stringResource(publishWord(stage)), onOpen, Modifier.padding(start = GhemotocSpace.small), isSmall = true)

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

/** The story's chapters, where a tap on the story opens its text instead, and its settings. */
@Composable
private fun EditorMenu(place: ChapterPlace) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    val navigator = LocalAppNavigator.current
    val parts = if (place.layout == POEM_LAYOUT) Res.string.appWrite__poems else Res.string.writing__storyCard__chapters
    val hasList = hasRoomForColumn()
    Box {
        MoreOptionsButton { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) {
            if (hasList) MenuLine(stringResource(parts), close) { navigator.open(AppRoute.StoryChapters(place.storySlug)) }
            MenuLine(stringResource(Res.string.writing__storyCard__settings), close) {
                navigator.open(AppRoute.StorySettings(place.storySlug))
            }
        }
    }
}

/** Why the text isn't in the account, in a yellow card over the title; read out when it appears. */
@Composable
private fun SaveNote(state: SaveState, onCompare: () -> Unit) {
    val words = saveNote(state) ?: return
    val colors = GhemotocTokens.colors
    Column(
        Modifier.fillMaxWidth()
            .background(colors.cardYellow, RoundedCornerShape(GhemotocRadii.card))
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
