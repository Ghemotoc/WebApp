/*
 * One line at the foot of a page: a change that didn't go through, or one that can be taken back
 * (APPS-HUB-2; one part for every screen since S1-E16-17c, Notice on the design boards).
 * Who calls it: the story screens, the reader, the writer's page and a shelf's page.
 * What it calls next: Material 3's snackbar, which screen readers read out.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.SnackbarData
import androidx.compose.material3.SnackbarDuration
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.SnackbarResult
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The one thing a line can do, such as Undo. */
class NoticeAction(val words: String, val onTap: () -> Unit)

/**
 * The line.
 *
 * @param words what happened, or null for nothing.
 * @param onShown the line has gone again without its action.
 * @param action what can be done about it, or null; the line then stays longer.
 * @param event what the line is about: a new one shows again, even in the same words.
 */
@Composable
fun Notice(
    words: String?,
    onShown: () -> Unit,
    modifier: Modifier = Modifier,
    action: NoticeAction? = null,
    event: Any? = words,
) {
    val host = remember { SnackbarHostState() }
    LaunchedEffect(event) {
        if (words == null) return@LaunchedEffect
        val length = if (action == null) SnackbarDuration.Short else SnackbarDuration.Long
        val answer = host.showSnackbar(words, action?.words, duration = length)
        if (action != null && answer == SnackbarResult.ActionPerformed) action.onTap() else onShown()
    }
    SnackbarHost(host, modifier.windowInsetsPadding(WindowInsets.safeDrawing).padding(bottom = LocalBarRoom.current)) { NoticeBox(it) }
}

/**
 * The line itself, as wide as the page's words and 8 above what is under it: the tabs or the Continue
 * bar. Material's own Snackbar keeps its first line at a fixed height, which large text outgrows.
 */
@Composable
private fun NoticeBox(shown: SnackbarData) {
    val colors = GhemotocTokens.colors
    Row(
        Modifier.padding(start = GhemotocSpace.pageMargin, end = GhemotocSpace.pageMargin, bottom = GhemotocSpace.small)
            .widthIn(max = GhemotocSize.columnMax)
            .fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(colors.footerBand)
            .heightIn(min = GhemotocSize.touch)
            .padding(start = GhemotocSpace.large, end = GhemotocSpace.small),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            shown.visuals.message,
            Modifier.weight(1f).padding(vertical = GhemotocSpace.medium),
            style = GhemotocText.body,
            color = colors.onFooter,
        )
        shown.visuals.actionLabel?.let { words ->
            TextButton(shown::performAction, colors = ButtonDefaults.textButtonColors(contentColor = colors.onFooter)) {
                Text(words, style = GhemotocText.button)
            }
        }
    }
}
