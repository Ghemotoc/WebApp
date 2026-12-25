/*
 * The bar at the foot of a page that stays while the page scrolls (S1-E16-18a; BottomBar on the
 * design boards): the main button of a step, or the ways in for a visitor.
 * Who calls it: ListPage's foot, from Home without an account; the steps of a new story follow.
 * What it calls next: nothing; the screen passes its buttons.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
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
import androidx.compose.material3.HorizontalDivider
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The bar, with a fine line above it; [content] is a ButtonGroup or a reply field. */
@Composable
fun BottomBar(content: @Composable () -> Unit) {
    Column(Modifier.fillMaxWidth().background(GhemotocTokens.colors.paper)) {
        HorizontalDivider(color = GhemotocTokens.colors.border)
        Box(
            Modifier
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom))
                .padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.small),
            contentAlignment = Alignment.Center,
        ) { Box(Modifier.widthIn(max = GhemotocSize.columnMax).fillMaxWidth(), Alignment.Center) { content() } }
    }
}
