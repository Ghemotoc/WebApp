/*
 * The words under a phone's tabs (S1-E16-60; Robert, 1 Jan 2027). At rest a tab shows its icon only. When
 * the page is at its end and the finger keeps pulling up, the words come. They go when the page scrolls
 * up again or another tab opens.
 * Who calls it: each system's frame makes one, puts Modifier.showsTabWords() around the page and draws
 * the bar from it.
 * What it calls next: nothing; the page's own scrolling tells it how far the finger went.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Velocity
import tech.ghemotoc.ui.theme.GhemotocSize

/** Says whether the words show, and how far the finger is on the way there. */
class TabWords {
    private var pulledPixels by mutableFloatStateOf(0f)
    private var wholeWay by mutableFloatStateOf(1f)

    /** True from the moment the finger pulled far enough. */
    var areShown: Boolean by mutableStateOf(false)
        private set

    /**
     * How far the finger pulled past the end, from 0 to 1; 1 while the words show. A frame that grows its
     * bar follows it; with reduced motion it reads [areShown] alone.
     */
    val pulled: Float get() = if (areShown) 1f else (pulledPixels / wholeWay).coerceIn(0f, 1f)

    /** Back to icons: another tab opened, or the page scrolls up. */
    fun hide() {
        pulledPixels = 0f
        areShown = false
    }

    /**
     * Listens to a page's scrolling. It never takes a movement away from the page.
     *
     * @param farEnough how many pixels past the end bring the words.
     */
    fun listener(farEnough: Float): NestedScrollConnection {
        wholeWay = farEnough
        return PullListener(farEnough)
    }

    private inner class PullListener(private val farEnough: Float) : NestedScrollConnection {
        /** The finger goes down, so the page scrolls up. */
        override fun onPreScroll(available: Offset, source: NestedScrollSource): Offset {
            if (available.y > 0f) hide()
            return Offset.Zero
        }

        /** What the page couldn't scroll any more is what the finger pulled past its end. */
        override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
            // A page that rolls on by itself and hits its end isn't a pull.
            if (source == NestedScrollSource.UserInput && available.y < 0f && !areShown) {
                pulledPixels -= available.y
                if (pulledPixels >= farEnough) areShown = true
            }
            return Offset.Zero
        }

        /** The finger let go: a pull that was too short counts for nothing. */
        override suspend fun onPreFling(available: Velocity): Velocity {
            pulledPixels = 0f
            return Velocity.Zero
        }
    }
}

/** Put this around a page whose tabs get their words from [words]. */
@Composable
fun Modifier.showsTabWords(words: TabWords): Modifier {
    val farEnough = with(LocalDensity.current) { GhemotocSize.touch.toPx() }
    return nestedScroll(remember(words, farEnough) { words.listener(farEnough) })
}
