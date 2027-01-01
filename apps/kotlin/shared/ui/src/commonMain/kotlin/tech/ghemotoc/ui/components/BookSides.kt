/*
 * A list on the left of a fold and the page of its open row on the right, on a phone that is half open
 * like a book (S1-E16-39, boards A01, F03 and the others whose code ends in "th").
 * Who calls it: the Android frame around each of its screens (BookPosture.kt). No iPhone folds.
 * What it calls next: the list itself, BesideList for the page, and the rows (RowTo).
 *
 * How it behaves:
 *   - Nothing crosses the fold: each side is laid out like a phone as wide as that side, and a window
 *     opens on the right.
 *   - The list keeps its Back arrow; the page beside it has none.
 *   - Until a row is opened, or while the phone lies flat, the list takes the whole width. It stays at
 *     the same place in the tree, so it keeps its scroll and its open tab.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.material3.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.WindowInfo
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntSize
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalIsMenuPage
import tech.ghemotoc.ui.navigation.isSamePageAs
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Tells the models of these pages from the ones beside the editor and the chats. */
private const val MODELS_NAME = "book-sides"

/**
 * The fold of a phone that is half open like a book.
 *
 * @property start where it begins, from the left edge of the window.
 * @property end where it ends; the same as [start] on a screen that folds without a gap.
 */
data class Fold(val start: Dp, val end: Dp)

/** Where a window may begin while list and page stand on two sides; null while they don't. */
internal val LocalWindowsStart = compositionLocalOf<Dp?> { null }

/** The page open beside the list these rows are in, or null. */
internal val LocalPageBeside = compositionLocalOf<AppRoute?> { null }

/** True inside the row whose page is open beside the list. */
internal val LocalIsOpenRow = compositionLocalOf { false }

/**
 * The list, with the open page beside it.
 *
 * @param fold where the phone folds, or null while it isn't half open.
 * @param page the open page; null in it means that the list stands alone.
 * @param isBeside the pages that open beside this list. Every other one opens on top.
 * @param openPage draws a page.
 * @param list draws the list.
 */
@Composable
fun BookSides(
    fold: Fold?,
    page: OpenPage,
    isBeside: (AppRoute) -> Boolean,
    openPage: @Composable (AppRoute) -> Unit,
    list: @Composable () -> Unit,
) {
    val open = page.route.takeIf { fold != null }
    val windowsStart = fold?.end.takeIf { open != null }
    // What the menu and the page leave for the list. Asked of the layout, because the menu may be open or closed.
    var listWidth by remember { mutableIntStateOf(0) }
    Row {
        // Step 1: the list, always at this place in the tree.
        Box(Modifier.weight(1f).fillMaxHeight().onSizeChanged { listWidth = it.width }) {
            Side(listWidth.takeIf { open != null && it > 0 }, windowsStart) {
                CompositionLocalProvider(
                    LocalPageBeside provides open,
                    LocalAppNavigator provides listNavigator(page, isBeside, opensBeside = fold != null),
                    content = list,
                )
            }
        }
        // Step 2: the fold, and the page of the open row.
        if (open != null && fold != null) {
            val pageWidth = rightOf(fold)
            Box(Modifier.width(fold.end - fold.start))
            Box(Modifier.width(pageWidth).fillMaxHeight()) {
                Side(with(LocalDensity.current) { pageWidth.roundToPx() }, windowsStart) { PageOnRight(open, page, isBeside, openPage) }
            }
        }
    }
}

/** Opens the list's own pages beside it while the phone is half open, and on top while it isn't. */
@Composable
private fun listNavigator(page: OpenPage, isBeside: (AppRoute) -> Boolean, opensBeside: Boolean): AppNavigator {
    val outside = LocalAppNavigator.current
    return if (opensBeside) remember(outside, page) { BesideNavigator(outside, page, isBeside) } else outside
}

/** What is left of the window after the fold, without the room the phone's own bars take at the right. */
@Composable
private fun rightOf(fold: Fold): Dp {
    val density = LocalDensity.current
    val bars = with(density) { WindowInsets.safeDrawing.getRight(density, LocalLayoutDirection.current).toDp() }
    return windowSize().width - fold.end - bars
}

/** What one side shows, laid out like a phone of its [width] in pixels; null measures the whole window as always. */
@Composable
private fun Side(width: Int?, windowsStart: Dp?, content: @Composable () -> Unit) {
    val window = LocalWindowInfo.current
    val side = remember(window, width) { if (width == null) window else SideOfWindow(window, width) }
    CompositionLocalProvider(LocalWindowInfo provides side, LocalWindowsStart provides windowsStart, content = content)
}

/** The window as one side of the fold sees it. */
private class SideOfWindow(private val window: WindowInfo, private val width: Int) : WindowInfo by window {
    override val containerSize: IntSize get() = IntSize(width, window.containerSize.height)
}

/** The page of the open row, with a fine line at the fold and no Back arrow. */
@Composable
private fun PageOnRight(open: AppRoute, page: OpenPage, isBeside: (AppRoute) -> Boolean, openPage: @Composable (AppRoute) -> Unit) {
    val outside = LocalAppNavigator.current
    val closing = remember(outside, page) { ClosingNavigator(outside, page) }
    Box {
        CompositionLocalProvider(LocalAppNavigator provides closing, LocalIsMenuPage provides true) {
            BesideList(open, page, MODELS_NAME, isBeside) { openPage(open) }
        }
        VerticalDivider(Modifier.align(Alignment.CenterStart), color = GhemotocTokens.colors.border)
    }
}

/** A page that closes itself, such as a deleted thread, leaves the list where it is. */
private class ClosingNavigator(private val outside: AppNavigator, private val page: OpenPage) : AppNavigator {
    override fun open(route: AppRoute) = outside.open(route)

    override fun back() = page.show(null)
}

/** A row that opens [route]: it is marked while that page stands beside the list. */
@Composable
internal fun RowTo(route: AppRoute, row: @Composable () -> Unit) {
    val isOpen = LocalPageBeside.current?.isSamePageAs(route) == true
    CompositionLocalProvider(LocalIsOpenRow provides isOpen, content = row)
}

/** The box behind the open row, a little wider than its words. */
@Composable
internal fun Modifier.openRowMark(): Modifier {
    val box = GhemotocTokens.colors.surfaceBox
    val wider = GhemotocSpace.medium
    return drawBehind {
        val outside = wider.toPx()
        val corner = CornerRadius(GhemotocRadii.field.toPx())
        drawRoundRect(box, Offset(-outside, 0f), Size(size.width + outside * 2, size.height), corner)
    }
}
