/*
 * The tabs at the foot of a phone (APPS-ANDROID-1; S1-E16-19; its own file since S1-E16-18g).
 * Who calls it: PhoneFrame.
 * What it calls next: FrameResources for the names and icons.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.material3.ShortNavigationBar
import androidx.compose.material3.ShortNavigationBarItem
import androidx.compose.material3.ShortNavigationBarItemDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_TAB_NAME_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit
import tech.ghemotoc.ui.theme.sharedTextSize

/**
 * The Material 3 bottom bar with one item per tab, in its short form: 64 high (S1-E16-19). Each item has a written label, which TalkBack
 * reads with its "selected" state. The open tab is raspberry, icon and label, on a soft chip.
 *
 * The bar keeps its items clear of the system navigation bar and of the camera cut-out: turned
 * sideways, a phone's cut-out sits at the left or right edge, where Material's default insets
 * (system bars only) would let the first or last item slide under it (Robert, 16 Dec 2026:
 * nothing important under the cut-out in any orientation; skill review, 18 Dec 2026).
 *
 * @param openTab the tab shown as selected, or null on a screen outside the tabs.
 * @param onTabTapped called with the tab the member tapped.
 */
@Composable
internal fun PhoneBottomBar(openTab: TopLevelDestination?, onTabTapped: (TopLevelDestination) -> Unit) {
    // The words grow less than other text: four of them share one line (Sasha, 23 Dec 2026).
    WithTextLimit(LARGEST_TAB_NAME_SCALE) {
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            val names = TopLevelDestination.entries.map { tabLabel(it) }
            TabBar(openTab, tabNameSize(names, maxWidth / names.size), onTabTapped)
        }
    }
}

/** The bar's items, each with the same share of the width. @param nameSize the size of the four names. */
@Composable
private fun TabBar(openTab: TopLevelDestination?, nameSize: TextUnit, onTabTapped: (TopLevelDestination) -> Unit) {
    val edges = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)
    ShortNavigationBar(Modifier.lineOnTop(), containerColor = GhemotocTokens.colors.paper, windowInsets = edges) {
        TopLevelDestination.entries.forEach { destination ->
            ShortNavigationBarItem(
                selected = destination == openTab,
                onClick = { onTabTapped(destination) },
                icon = { TabIcon(destination, isOpen = destination == openTab) },
                label = { TabName(destination, nameSize) },
                colors = ShortNavigationBarItemDefaults.colors(
                    selectedIconColor = GhemotocTokens.colors.link,
                    selectedTextColorTopIconPosition = GhemotocTokens.colors.link,
                    selectedIndicatorColor = openTabMark(),
                ),
            )
        }
    }
}

/** The fine line that parts the white bar from the white page. */
@Composable
private fun Modifier.lineOnTop(): Modifier {
    val color = GhemotocTokens.colors.border
    return drawWithContent {
        drawContent()
        drawRect(color, size = Size(size.width, GhemotocFixed.line.toPx()))
    }
}

/**
 * The size of the names under the tabs. If one doesn't fit in [room], all of them get smaller together,
 * so that they never differ, but never under their normal size.
 */
@Composable
internal fun tabNameSize(names: List<String>, room: Dp): TextUnit {
    val style = GhemotocText.tabName
    val measurer = rememberTextMeasurer()
    val widest = names.maxOf { measurer.measure(it, style, maxLines = 1).size.width }
    return with(LocalDensity.current) {
        val normal = Density(density, fontScale = 1f).run { style.fontSize.toPx() }
        sharedTextSize(style.fontSize.toPx(), widest.toFloat(), room.toPx(), normal).toSp()
    }
}

/**
 * A tab's name on one line, as Material 3 asks. A name that is still too long ends in "…" instead of
 * pushing the bar taller. TalkBack reads the whole name, because the item takes its accessible name
 * from the full text.
 *
 * @param size the size all names share.
 */
@Composable
private fun TabName(destination: TopLevelDestination, size: TextUnit) =
    Text(tabLabel(destination), fontSize = size, style = GhemotocText.tabName, maxLines = 1, overflow = TextOverflow.Ellipsis)

/**
 * The soft chip behind the open tab's icon: the box color by day, a lighter grey at night
 * (S1-E16-51; Robert, 1 Jan 2027: "Option 1, calm").
 */
@Composable
private fun openTabMark(): Color {
    val colors = GhemotocTokens.colors
    return if (colors === GhemotocNightColors) colors.surfaceBoxInner else colors.surfaceBox
}
