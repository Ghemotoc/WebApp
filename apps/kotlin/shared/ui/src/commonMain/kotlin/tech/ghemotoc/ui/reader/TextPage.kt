/*
 * The page that text is read on: a bar over it, the line that fills under it, and both out of the
 * way at a tap (its own file since S1-E16-27; boards B02, X11 and A13, the TextPage template).
 * Who calls it: ReaderPage for a chapter and GuidePage for a writing guide.
 * What it calls next: ReaderFoot; the caller draws the bar and the text.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.traversalIndex
import tech.ghemotoc.data.TimeLeftPlace
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * The page.
 *
 * @param percent how much is read.
 * @param words what is left, such as "9 min left", or null when there is nothing to say.
 * @param pageColour the page behind the words and the bars.
 * @param timeLeft where the reader wants the minutes left.
 * @param bar the ScreenTopBar.
 * @param text a list that keeps the room it is given at its top and foot, and calls onTap.
 */
@Composable
internal fun TextPage(
    percent: Int,
    words: String?,
    pageColour: Color,
    timeLeft: TimeLeftPlace,
    bar: @Composable () -> Unit,
    text: @Composable (room: PaddingValues, onTap: () -> Unit) -> Unit,
) {
    var areBarsShown by rememberSaveable { mutableStateOf(true) }
    var barHeight by remember { mutableIntStateOf(0) }
    var footHeight by remember { mutableIntStateOf(0) }
    Box(Modifier.fillMaxSize()) {
        // The bars lie over the text and the text keeps clear of them, so hiding them moves no line.
        val room = with(LocalDensity.current) { PaddingValues(top = barHeight.toDp(), bottom = footHeight.toDp() + GhemotocSpace.small) }
        text(room) { areBarsShown = !areBarsShown }
        AnimatedVisibility(areBarsShown, enter = fadeIn(), exit = fadeOut()) {
            // Drawn over the text, but read out before it.
            val readFirst = Modifier.semantics {
                isTraversalGroup = true
                traversalIndex = -1f
            }
            Box(readFirst.onSizeChanged { barHeight = it.height }) { bar() }
        }
        ReaderFoot(
            words,
            percent,
            pageColour,
            // "At the foot of the page" keeps the minutes in sight; "In the chapter bar" hides them with it.
            isWhole = areBarsShown || timeLeft == TimeLeftPlace.Page,
            Modifier.align(Alignment.BottomCenter).onSizeChanged { footHeight = maxOf(footHeight, it.height) },
        )
    }
}
