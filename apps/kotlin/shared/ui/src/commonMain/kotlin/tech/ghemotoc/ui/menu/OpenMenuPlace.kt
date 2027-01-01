/*
 * The chip of the open page in a tablet's menu (S1-E16-51, 53).
 * Who calls it: Android's menu, for its pages, and MenuFoot for the account.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.menu

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Shape
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.runsOnIphone

/**
 * Marks the open page: white with a fine line, so that it shows on the panel. Apple's menu has its own
 * color behind it, so there the mark is the soft box color its other rows have.
 */
@Composable
fun Modifier.openMenuPlace(isOpenPlace: Boolean, shape: Shape): Modifier {
    if (!isOpenPlace) return this
    val colors = GhemotocTokens.colors
    if (runsOnIphone) return background(colors.field, shape)
    return background(colors.surfaceBoxInner, shape).border(GhemotocFixed.line, colors.panelBorder, shape)
}
