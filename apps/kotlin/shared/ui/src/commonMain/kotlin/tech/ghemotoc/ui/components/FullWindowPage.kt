/*
 * A window for a task with steps or a long text: write a new story, publish, compare two versions
 * (S1-E16-18d; the full form of WindowPage in Sasha's rules of 23 Dec 2026). A short task or a
 * question is a WindowPage.
 * Who calls it: CompareVersions, the steps of a new story (S1-E16-35) and the chapters of a
 * classic to download (S1-E16-32).
 * What it calls next: FullWindow for the window itself, BottomBar for its buttons, and whatever the screen puts in it.
 *
 * It decides the size, the margins, the bar and where the buttons stand: the whole screen on a
 * phone, and a dialog of 480, as tall as its content, on a wider window.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.SheetValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.platform.FullWindow
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.resources.appStory__back
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The window.
 *
 * @param title what the window is for; it stands in the middle of the bar.
 * @param onClose closes it and changes nothing.
 * @param onBack goes one step back inside the window, or null on its first step.
 * @param step where the person is, such as "2 of 5", or null for a window of one step. A new one is
 *   read out and starts at its top.
 * @param scroll how far the content is scrolled, for a window that opens at a certain place; null for
 *   a content that scrolls itself, such as a list of a thousand rows.
 * @param head what stays in sight under the bar while the content scrolls, such as tabs, or null.
 * @param buttons its buttons, the main one first; they stay in sight while the content scrolls.
 * @param buttonNote a small line under the buttons, or null.
 * @param content between the bar and the buttons, inside the margins; its words and buttons start at the left (S1-E16-81).
 */
@Composable
internal fun FullWindowPage(
    title: String,
    onClose: () -> Unit,
    onBack: (() -> Unit)? = null,
    step: String? = null,
    scroll: ScrollState? = key(step) { rememberScrollState() },
    head: (@Composable () -> Unit)? = null,
    buttons: (@Composable () -> Unit)? = null,
    buttonNote: String? = null,
    content: @Composable () -> Unit,
) {
    val fillsScreen = !hasSideMenu(windowSize()) && LocalWindowsStart.current == null
    // The phone's own Back goes a step back too.
    WindowFrame(onBack ?: onClose, onClose, isSheet = fillsScreen && isApplePhone, fillsScreen) {
        Column(if (fillsScreen) Modifier.fillMaxSize() else Modifier) {
            StepBar(title, step, onBack, onClose, hasRoom = !fillsScreen, if (fillsScreen) Modifier.plainBar() else Modifier)
            if (head != null) {
                val room = Modifier.padding(horizontal = GhemotocSpace.sheetEdge).padding(top = GhemotocSpace.medium, bottom = GhemotocSpace.small)
                Box(Modifier.fillMaxWidth().then(room)) { head() }
            }
            // fill = false: a short window ends under its content.
            Column(
                Modifier
                    .weight(1f, fill = fillsScreen)
                    .then(if (scroll == null) Modifier else Modifier.verticalScroll(scroll))
                    .fillMaxWidth()
                    .padding(horizontal = GhemotocSpace.sheetEdge)
                    // The head keeps its own room under it, so that text never touches it while it scrolls.
                    .padding(top = if (head == null) GhemotocSpace.medium else GhemotocSpace.tiny, bottom = GhemotocSpace.large),
            ) { CompositionLocalProvider(LocalButtonPlace provides ButtonPlace.InColumn, content = content) }
            if (buttons != null) BottomBar { WindowButtons(buttons, buttonNote) }
        }
    }
}

/** The buttons, with a small line under them where there is one. */
@Composable
private fun WindowButtons(buttons: @Composable () -> Unit, note: String?) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        ButtonGroup(buttons = buttons)
        if (note != null) SmallLine(note)
    }
}

/**
 * What the window stands in: Apple's sheet or the whole screen on a phone, a dialog on a wider window.
 *
 * @param onSystemBack what Android's Back does.
 * @param onClose Apple's sheet was swiped away, or a tap outside a dialog.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun WindowFrame(onSystemBack: () -> Unit, onClose: () -> Unit, isSheet: Boolean, fillsScreen: Boolean, page: @Composable () -> Unit) {
    val colors = GhemotocTokens.colors
    val paper = if (fillsScreen) colors.paper else colors.surfaceDialog
    if (isSheet) {
        // Open or closed, never half: the buttons must stay above the keyboard.
        val state = rememberBottomSheetState(SheetValue.Hidden, setOf(SheetValue.Hidden, SheetValue.Expanded))
        ModalBottomSheet(onClose, sheetState = state, containerColor = paper) {
            InWindow { Box(Modifier.imePadding()) { page() } }
        }
        return
    }
    val shape = if (fillsScreen) RectangleShape else RoundedCornerShape(GhemotocRadii.dialog)
    val size = if (fillsScreen) {
        Modifier.fillMaxSize()
    } else {
        // In the middle of the page, so the room of the menu beside it counts at the start.
        Modifier.padding(start = LocalWindowsStart.current ?: LocalSideMenu.current.width).padding(GhemotocSpace.section).widthIn(max = GhemotocSize.widestForm)
    }
    // A tap beside a dialog and Back are one event here, so a window with steps only goes a step back.
    FullWindow(onSystemBack) {
        // Android's window reaches under the clock and the keyboard, so its content makes room for them: a
        // page inside its paper, a dialog around it. Apple's window ends above them by itself. Read in here,
        // because the page behind the window has other edges.
        val room = if (isApplePhone) Modifier else Modifier.windowInsetsPadding(WindowInsets.safeDrawing)
        val around = if (fillsScreen) Modifier else room
        val inside = if (fillsScreen) room else Modifier
        InWindow { Box(around.then(size).clip(shape).background(paper).then(inside).imePadding()) { page() } }
    }
}

/**
 * The title in the middle, with Close and the step around it. After the first step Back stands in
 * the place of Close; a wide window has room for both.
 */
@Composable
private fun StepBar(
    title: String,
    step: String?,
    onBack: (() -> Unit)?,
    onClose: () -> Unit,
    hasRoom: Boolean,
    modifier: Modifier,
) {
    val close: @Composable () -> Unit = { IconButton(GhemotocIcons.Close, stringResource(Res.string.appLibrary__close), onClose) }
    CenteredBar(
        modifier,
        start = {
            if (onBack == null) close() else IconButton(GhemotocIcons.ArrowLeft, stringResource(Res.string.appStory__back), onBack)
        },
        end = {
            if (step != null) StepText(step)
            if (onBack != null && hasRoom) close()
        },
    ) {
        Text(
            title,
            Modifier.semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            // Centered for the second line that large text may need.
            style = GhemotocText.titleBar.centered(),
            color = GhemotocTokens.colors.heading,
            maxLines = if (hasLargeText()) 2 else 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

/** "2 of 5", read out with each new step. */
@Composable
private fun StepText(step: String) = Text(
    step,
    Modifier.padding(horizontal = GhemotocSpace.medium).semantics { liveRegion = LiveRegionMode.Polite },
    style = GhemotocText.meta,
    color = GhemotocTokens.colors.meta,
)
