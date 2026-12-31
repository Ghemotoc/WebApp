/*
 * A panel at the end of a wide tablet's page, which stays readable beside it (S1-E16-36; board B03).
 * Who calls it: NotesWindow and CommentsPanel, beside a chapter.
 * What it calls next: whatever it holds, which lays itself out as on a phone.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.DpSize
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The panel.
 *
 * @param title its name, which a screen reader reads out when the panel opens.
 * @param onClose its one way out.
 * @param foot what stays in sight under the content, such as a field; null for none.
 * @param content fills the room between them and scrolls by itself.
 */
@Composable
fun SidePanel(title: String, onClose: () -> Unit, foot: (@Composable () -> Unit)?, content: @Composable BoxScope.() -> Unit) {
    val colors = GhemotocTokens.colors
    // Its margins and columns follow its own width, not the tablet's.
    CompositionLocalProvider(LocalPanelSize provides DpSize(GhemotocSize.sidePanel, windowSize().height)) {
        Column(
            Modifier
                .fillMaxHeight()
                .background(colors.surface)
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Vertical + WindowInsetsSides.End))
                .width(GhemotocSize.sidePanel)
                .semantics { isTraversalGroup = true },
        ) {
            PanelBar(title, onClose)
            Box(Modifier.weight(1f).fillMaxWidth(), content = content)
            if (foot != null) {
                HorizontalDivider(color = colors.border)
                Box(Modifier.padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.small)) { foot() }
            }
        }
    }
}

/** The name at the left and the cross at the right. */
@Composable
private fun PanelBar(title: String, onClose: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = GhemotocSize.bar)
            .padding(start = GhemotocSpace.pageMargin, end = GhemotocSpace.tiny),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            title,
            Modifier.weight(1f).semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = GhemotocText.titleWindow,
            color = GhemotocTokens.colors.heading,
        )
        IconButton(GhemotocIcons.Close, stringResource(Res.string.appLibrary__close), onClose)
    }
}
