/*
 * Two or three tabs in the middle of the page (S1-E16-18b; TabsRow on the design boards; it was the
 * Library's own part before).
 * Who calls it: the Library (Shelves, Lists, History) and Search (Stories, Writers).
 * What it calls next: whatever the screen passes as onPick.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The tabs, equally wide. Names too long for the usual width get the whole page; when that isn't
 * enough either, as with large text, the tabs stand under each other, so that no name breaks in the
 * middle of a word.
 *
 * @param names what each tab says, in order.
 * @param picked the place of the open one.
 */
@Composable
internal fun TabsRow(names: List<String>, picked: Int, onPick: (Int) -> Unit, modifier: Modifier = Modifier) {
    BoxWithConstraints(modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
        // Large text gets wider tabs, up to the page.
        val widest = GhemotocSize.tabsWidest * LocalDensity.current.fontScale.coerceAtLeast(1f)
        val usual = minOf(widest, maxWidth)
        val fitting = listOf(usual, maxWidth).firstOrNull { doNamesFit(names, roomForAName(it, names.size)) }
        val width = fitting ?: usual
        val track = Modifier
            .width(width)
            .background(if (isOnLilac()) GhemotocTokens.colors.surfaceBoxInner else GhemotocTokens.colors.surfaceBox, RoundedCornerShape(GhemotocRadii.field))
            .padding(GhemotocSpace.hairline)
            .selectableGroup()
        val tab: @Composable (Int, Modifier) -> Unit = { index, size ->
            TabChoice(names[index], index == picked, onPick = { onPick(index) }, size)
        }
        if (fitting != null) {
            Row(track) { names.indices.forEach { tab(it, Modifier.weight(1f)) } }
        } else {
            Column(track) { names.indices.forEach { tab(it, Modifier.fillMaxWidth()) } }
        }
    }
}

/** What a name gets of tabs that are [width] wide together. */
@Composable
private fun roomForAName(width: Dp, count: Int): Dp = (width - GhemotocSpace.hairline * 2) / count - GhemotocSpace.tiny * 2

/** True when every name fits on one line of [room], also as the open tab, which is bolder. */
@Composable
private fun doNamesFit(names: List<String>, room: Dp): Boolean {
    val measurer = rememberTextMeasurer()
    val style = GhemotocText.label
    val roomInPixels = with(LocalDensity.current) { room.toPx() }
    return names.all { measurer.measure(it, style, softWrap = false).size.width <= roomInPixels }
}

/** One tab; the open one stands on the inner box color, in the heading's color. */
@Composable
private fun TabChoice(name: String, isPicked: Boolean, onPick: () -> Unit, modifier: Modifier) {
    val colors = GhemotocTokens.colors
    // On an empty page's lilac the two fills change places, so the track still shows (S1-E16-80).
    val pickedFill = if (isOnLilac()) colors.surfaceBox else colors.surfaceBoxInner
    val fill = if (isPicked) Modifier.background(pickedFill) else Modifier
    Box(
        modifier
            // Before the clip: Compose then widens the area a finger can press to 48.
            .selectable(selected = isPicked, role = Role.Tab, onClick = onPick)
            .clip(RoundedCornerShape(GhemotocFixed.cornerTab))
            .then(fill)
            // The track shows around the tab, and the two together are as tall as the tabs.
            .heightIn(min = GhemotocSize.tabs - GhemotocSpace.hairline * 2)
            .padding(horizontal = GhemotocSpace.tiny, vertical = GhemotocSpace.small),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            name,
            style = if (isPicked) GhemotocText.label else GhemotocText.body,
            color = if (isPicked) colors.heading else colors.body,
            textAlign = TextAlign.Center,
        )
    }
}
