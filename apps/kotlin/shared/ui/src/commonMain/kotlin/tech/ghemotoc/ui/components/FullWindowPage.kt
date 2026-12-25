/*
 * A window for a task with steps or a long text: write a new story, publish, compare two versions
 * (S1-E16-18d; the full form of WindowPage in Sasha's rules of 23 Dec 2026). A short task or a
 * question is a WindowPage.
 * Who calls it: CompareVersions; later the steps of a new story, publishing and the other forms.
 * What it calls next: BottomBar for its buttons, and whatever the screen puts in it.
 *
 * It decides the size, the margins, the bar and where the buttons stand: the whole screen on a
 * phone, and a dialog of 480, as tall as its content, on a wider window.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.SheetValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.WithTextLimit

/**
 * The window.
 *
 * @param title what the window is for; it stands in the middle of the bar.
 * @param onClose closes it and changes nothing.
 * @param step where the person is, such as "2 of 5", or null for a window of one step.
 * @param scroll how far the content is scrolled, for a window that opens at a certain place.
 * @param head what stays in sight under the bar while the content scrolls, such as tabs, or null.
 * @param buttons its buttons, the main one first; they stay in sight while the content scrolls.
 * @param content between the bar and the buttons, inside the margins.
 */
@Composable
internal fun FullWindowPage(
    title: String,
    onClose: () -> Unit,
    step: String? = null,
    scroll: ScrollState = rememberScrollState(),
    head: (@Composable () -> Unit)? = null,
    buttons: (@Composable () -> Unit)? = null,
    content: @Composable () -> Unit,
) {
    val fillsScreen = !hasSideMenu(windowSize())
    WindowFrame(onClose, isSheet = fillsScreen && isApplePhone, fillsScreen) {
        val barColor = if (fillsScreen) GhemotocTokens.colors.navGlass else Color.Transparent
        Column(if (fillsScreen) Modifier.fillMaxSize() else Modifier) {
            StepBar(title, step, onClose, Modifier.background(barColor))
            if (head != null) {
                Box(Modifier.fillMaxWidth().padding(horizontal = GhemotocSpace.sheetEdge).padding(top = GhemotocSpace.medium)) { head() }
            }
            // fill = false: a short window ends under its content.
            Column(
                Modifier
                    .weight(1f, fill = fillsScreen)
                    .verticalScroll(scroll)
                    .fillMaxWidth()
                    .padding(horizontal = GhemotocSpace.sheetEdge)
                    .padding(top = GhemotocSpace.medium, bottom = GhemotocSpace.large),
            ) { content() }
            if (buttons != null) BottomBar { ButtonGroup(buttons = buttons) }
        }
    }
}

/** What the window stands in: Apple's sheet or the whole screen on a phone, a dialog on a wider window. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun WindowFrame(onClose: () -> Unit, isSheet: Boolean, fillsScreen: Boolean, page: @Composable () -> Unit) {
    val colors = GhemotocTokens.colors
    val paper = if (fillsScreen) colors.paper else colors.surfaceDialog
    if (isSheet) {
        // Open or closed, never half: the buttons must stay above the keyboard.
        val state = rememberBottomSheetState(SheetValue.Hidden, setOf(SheetValue.Hidden, SheetValue.Expanded))
        ModalBottomSheet(onClose, sheetState = state, containerColor = paper) {
            // A window is outside the page's theme on some phones, so the limit on large text is set again.
            WithTextLimit { Box(Modifier.imePadding()) { page() } }
        }
        return
    }
    val shape = if (fillsScreen) RectangleShape else RoundedCornerShape(GhemotocRadii.dialog)
    val size = if (fillsScreen) {
        Modifier.fillMaxSize()
    } else {
        // In the middle of the page, so the room of the menu beside it counts at the start.
        Modifier.padding(start = LocalSideMenu.current.width).padding(GhemotocSpace.section).widthIn(max = GhemotocSize.widestForm)
    }
    Dialog(onClose, DialogProperties(usePlatformDefaultWidth = false)) {
        WithTextLimit { Box(size.clip(shape).background(paper).imePadding()) { page() } }
    }
}

/** Close, the title in the middle and the step at the end. */
@Composable
private fun StepBar(title: String, step: String?, onClose: () -> Unit, modifier: Modifier) {
    CenteredBar(
        modifier,
        start = { IconButton(GhemotocIcons.Close, stringResource(Res.string.appLibrary__close), onClose) },
        end = {
            if (step != null) {
                Text(step, Modifier.padding(end = GhemotocSpace.medium), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            }
        },
    ) {
        Text(
            title,
            Modifier.semantics { heading() },
            style = GhemotocText.titleBar,
            color = GhemotocTokens.colors.heading,
            maxLines = if (hasLargeText()) 2 else 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}
