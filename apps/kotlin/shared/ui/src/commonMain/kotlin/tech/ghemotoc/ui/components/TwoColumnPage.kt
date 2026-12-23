/*
 * A page that is one long column on a phone and two beside each other on a wide window
 * (APPS-HUB-7; boards A01, B01 and C04 at foldable and tablet size).
 * Who calls it: Home, the story page and the writer's page.
 * What it calls next: whatever the page puts in its two parts.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.theme.GhemotocRadii

/** The room above the cover or the face in a coloured head; a head on the page brings its own. */
private val HeadPanelTop = 24.dp

/** The head's share of the width; the lists get the rest (the foldable boards). */
private const val HEAD_SHARE = 0.44f

/**
 * The page. Each column scrolls by itself, so the head stays in sight while the list moves.
 *
 * @param headColour the colour the head stands on in its own column, or none.
 * @param head what comes first: the cover or the name, and the main button.
 * @param rest what follows it: the lists.
 */
@Composable
internal fun TwoColumnPage(
    headColour: Color = Color.Unspecified,
    head: LazyListScope.() -> Unit,
    rest: LazyListScope.() -> Unit,
) {
    if (!hasTwoColumns(windowSize())) {
        LazyColumn(Modifier.fillMaxSize()) {
            head()
            rest()
            pageFoot()
        }
        return
    }
    Row(Modifier.fillMaxSize()) {
        // Each column keeps clear of a camera at its own side only.
        val left = Modifier.weight(HEAD_SHARE).fillMaxHeight().consumeWindowInsets(sideOf(WindowInsetsSides.End))
        val above = if (headColour.isSpecified) HeadPanelTop else 0.dp
        LazyColumn(left.headPanel(headColour), contentPadding = PaddingValues(top = above)) {
            head()
            pageFoot()
        }
        LazyColumn(Modifier.weight(1f - HEAD_SHARE).fillMaxHeight().consumeWindowInsets(sideOf(WindowInsetsSides.Start))) {
            rest()
            pageFoot()
        }
    }
}

/** The insets of one side of the window. */
@Composable
private fun sideOf(side: WindowInsetsSides): WindowInsets = WindowInsets.safeDrawing.only(side)

/** The rounded box in the head's colour; a head without one stands on the page. */
private fun Modifier.headPanel(colour: Color): Modifier {
    if (!colour.isSpecified) return this
    return padding(start = 16.dp, bottom = 16.dp).clip(RoundedCornerShape(GhemotocRadii.card)).background(colour)
}

private fun LazyListScope.pageFoot() = item(key = "foot") { PageFoot() }
