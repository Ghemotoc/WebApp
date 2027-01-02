/*
 * The color a page and its bar have together (S1-E16-80). Most pages have the quiet one. An empty page is
 * lilac by day, from the clock to the foot, and as dark as every page at night.
 * Who provides it: ListPage and PushedPage, each for its own bar and content, and WithContinueBar for the bar at the foot.
 * Who calls it: EmptyPage takes the lilac; the bars, StatusBarStrip and TabsRow read it.
 * What it calls next: TakesClockStrip, so the strip behind the clock has the color too.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import tech.ghemotoc.ui.navigation.TakesClockStrip
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Over this brightness the quiet page is the one of the day. */
private const val LIGHT_PAGE = 0.5f

/**
 * One page's choice.
 *
 * @property around the place a bar floats over, when this page is in one: it follows its page.
 * @property isLilac true while an empty page is shown.
 */
internal class PageColor(val around: PageColor? = null) {
    var isLilac by mutableStateOf(false)
}

/** The page around this part, or null in a window, which keeps the quiet color. */
internal val LocalPageColor = staticCompositionLocalOf<PageColor?> { null }

/** True while the page around this part is an empty one. */
@Composable
internal fun isOnEmptyPage(): Boolean = LocalPageColor.current?.isLilac == true

/** True for the lilac by day; at night an empty page has the color of every page. */
@Composable
internal fun isOnLilac(): Boolean = isOnEmptyPage() && GhemotocTokens.colors.paper.luminance() > LIGHT_PAGE

/** What the page and its bar are painted in. */
@Composable
internal fun pageColor(): Color = if (isOnLilac()) GhemotocTokens.colors.hero else GhemotocTokens.colors.paper

/** Gives the page inside its own color, so a page beside it or over it keeps the quiet one. */
@Composable
internal fun WithPageColor(content: @Composable () -> Unit) {
    val around = LocalPageColor.current
    val color = remember(around) { PageColor(around) }
    CompositionLocalProvider(LocalPageColor provides color, content = content)
}

/** Makes the page around this part an empty one for as long as this is on the screen. */
@Composable
internal fun TakesEmptyPageColor() {
    val page = LocalPageColor.current ?: return
    DisposableEffect(page) {
        val colored = listOfNotNull(page, page.around)
        colored.forEach { it.isLilac = true }
        onDispose { colored.forEach { it.isLilac = false } }
    }
    if (isOnLilac()) TakesClockStrip(pageColor(), reachesTheFoot = false)
}
