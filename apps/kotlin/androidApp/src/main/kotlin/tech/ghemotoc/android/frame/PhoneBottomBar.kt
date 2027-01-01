/*
 * The tabs at the foot of a phone (APPS-ANDROID-1; S1-E16-19; its own file since S1-E16-18g). Since
 * S1-E16-60 they show icons only, and their words come when the finger pulls past the page's end
 * (Robert, 1 Jan 2027: "phone tabs with icons only").
 * Who calls it: PhoneFrame.
 * What it calls next: FrameResources for the names and icons; TabWords in :shared:ui says when the words show.
 */
package tech.ghemotoc.android.frame

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.indication
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.PlainTooltip
import androidx.compose.material3.Text
import androidx.compose.material3.TooltipAnchorPosition
import androidx.compose.material3.TooltipBox
import androidx.compose.material3.TooltipDefaults
import androidx.compose.material3.ripple
import androidx.compose.material3.rememberTooltipState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.lerp
import tech.ghemotoc.ui.navigation.TabWords
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.state.systemReducesMotion
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocNightColors
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_TAB_NAME_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit
import tech.ghemotoc.ui.theme.sharedTextSize

/**
 * The bar with one icon a tab: 56 high, and 64 while the words show. TalkBack always reads a tab's name
 * and which one is open. Holding a finger on an icon shows its word, also for somebody who can't swipe
 * (WCAG 2.2, 2.5.1).
 *
 * The bar keeps its tabs clear of the system navigation bar and of the camera cut-out: turned
 * sideways, a phone's cut-out sits at the left or right edge (Robert, 16 Dec 2026: nothing important
 * under the cut-out in any orientation).
 *
 * @param openTab the tab shown as open, or null on a screen outside the tabs.
 * @param isVisitor nobody is signed in, so the fourth tab is called "Log in".
 * @param words says whether the words show, and how far the finger is on the way there.
 * @param onTabTapped called with the tab the member tapped.
 */
@Composable
internal fun PhoneBottomBar(openTab: TopLevelDestination?, isVisitor: Boolean, words: TabWords, onTabTapped: (TopLevelDestination) -> Unit) {
    val shown = shownPart(words)
    val edges = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)
    // The words grow less than other text: four of them share one line (Sasha, 23 Dec 2026).
    WithTextLimit(LARGEST_TAB_NAME_SCALE) {
        BoxWithConstraints(Modifier.fillMaxWidth().background(GhemotocTokens.colors.paper).lineOnTop().windowInsetsPadding(edges)) {
            val tabs = TopLevelDestination.entries
            val names = tabs.map { tabLabel(it, isVisitor) }
            val nameSize = tabNameSize(names, maxWidth / names.size - GhemotocSpace.tiny * 2)
            Row(Modifier.fillMaxWidth().selectableGroup()) {
                tabs.forEachIndexed { place, tab ->
                    // Material's box gives its modifier to a part inside it, so each tab's share of the width stands here.
                    Box(Modifier.weight(1f)) {
                        HeldWord(names[place]) {
                            PhoneTab(tab, names[place], nameSize, isOpen = tab == openTab, shown) { onTabTapped(tab) }
                        }
                    }
                }
            }
        }
    }
}

/** How much of the words shows, from 0 to 1. With reduced motion they are there at once or not at all. */
@Composable
private fun shownPart(words: TabWords): Float {
    val isStill = systemReducesMotion()
    val goal = if (isStill) (if (words.areShown) 1f else 0f) else words.pulled
    val part by animateFloatAsState(goal, if (isStill) snap() else spring(), label = "tab words")
    return part
}

/** One tab: its icon on the chip, and as much of its name as shows now. */
@Composable
private fun PhoneTab(tab: TopLevelDestination, name: String, nameSize: TextUnit, isOpen: Boolean, shown: Float, onTap: () -> Unit) {
    val colors = GhemotocTokens.colors
    val touches = remember { MutableInteractionSource() }
    val ink = if (isOpen) colors.link else colors.heading
    Column(
        Modifier
            .fillMaxWidth()
            .selectable(isOpen, touches, indication = null, role = Role.Tab, onClick = onTap)
            .semantics { contentDescription = name }
            .heightIn(min = lerp(GhemotocSize.phoneTabs, GhemotocSize.phoneTabsWithWords, shown)),
        Arrangement.Center,
        Alignment.CenterHorizontally,
    ) {
        // The whole tab can be pressed; the press shows on the chip alone, as Material draws it.
        Box(
            Modifier
                .size(GhemotocSize.menuMarkWidth, GhemotocSize.phoneTabMark)
                .clip(CircleShape)
                .background(if (isOpen) openTabMark() else Color.Transparent)
                .indication(touches, ripple()),
            Alignment.Center,
        ) { TabIcon(tab, isOpen, ink) }
        // Silent: the tab itself already has this name.
        Text(
            name,
            Modifier.clearAndSetSemantics {}.partOfHeight(shown).padding(top = GhemotocSpace.tiny),
            color = ink,
            fontSize = nameSize,
            style = GhemotocText.tabName,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

/** Takes only [shown] of its own height, from the top, and is as faint as it is short. */
private fun Modifier.partOfHeight(shown: Float): Modifier = alpha(shown).clipToBounds().layout { measurable, constraints ->
    val whole = measurable.measure(constraints)
    layout(whole.width, (whole.height * shown).toInt()) { whole.place(0, 0) }
}

/** Shows [word] over the tab while a finger holds it, or a mouse stands on it. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun HeldWord(word: String, tab: @Composable () -> Unit) {
    val colors = GhemotocTokens.colors
    TooltipBox(
        positionProvider = TooltipDefaults.rememberTooltipPositionProvider(TooltipAnchorPosition.Above),
        tooltip = {
            PlainTooltip(containerColor = colors.heading, contentColor = colors.paper) { Text(word, style = GhemotocText.body) }
        },
        // The word stays until the next touch, so that a slow reader has time for it (WCAG 2.2, 1.4.13).
        state = rememberTooltipState(isPersistent = true),
        content = tab,
    )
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
 * The soft chip behind the open tab's icon: the box color by day, a lighter grey at night
 * (S1-E16-51; Robert, 1 Jan 2027: "Option 1, calm").
 */
@Composable
private fun openTabMark(): Color {
    val colors = GhemotocTokens.colors
    return if (colors === GhemotocNightColors) colors.surfaceBoxInner else colors.surfaceBox
}
