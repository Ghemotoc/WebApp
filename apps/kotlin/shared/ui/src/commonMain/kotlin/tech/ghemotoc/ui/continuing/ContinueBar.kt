/*
 * The bar above a phone's tabs that goes on with the story being read, on the first page of Library,
 * Write and Profile (S1-E16-48; Robert, 31 Dec 2026). Home has its own card and a tablet has
 * ContinueBox in its menu.
 * Who calls it: TabRoot, which both phones' frames draw.
 * What it calls next: the ContinueReadingKeeper that the frame provides, then the reader.
 */
package tech.ghemotoc.ui.continuing

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LocalBarRoom
import tech.ghemotoc.ui.components.WithPageColor
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.pageColor
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__continue__button
import tech.ghemotoc.ui.resources.library__continue__buttonLabel
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.withoutLastWordAlone
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The story to continue, kept once by each phone's frame; null in a preview, which then has no bar. */
val LocalContinueReading = staticCompositionLocalOf<ContinueReadingKeeper?> { null }

/** Whether the first page of [tab] has the bar: not Home, which has a card, and not beside a menu. */
fun hasContinueBar(tab: TopLevelDestination, menu: SideMenu, isPhoneWindow: Boolean): Boolean =
    tab != TopLevelDestination.Home && menu == SideMenu.None && isPhoneWindow

/**
 * A tab's first page with the bar over its foot. Without a story to continue there is only the page.
 *
 * @param tab the page's tab.
 * @param modifier size and padding from the frame.
 */
@Composable
internal fun WithContinueBar(tab: TopLevelDestination, modifier: Modifier, page: @Composable (Modifier) -> Unit) {
    val keeper = LocalContinueReading.current
    val hasBar = keeper != null && hasContinueBar(tab, LocalSideMenu.current, isPhoneWindow = !hasSideMenu(windowSize()))
    val reading = if (keeper != null && hasBar) storyToContinue(keeper) else null
    var barHeight by remember { mutableStateOf(0) }
    val room = if (reading == null) GhemotocSpace.none else with(LocalDensity.current) { barHeight.toDp() }
    // One color for both: behind the bar an empty page stays lilac (S1-E16-80).
    WithPageColor {
        Box(modifier) {
            // The page stays at this place in the tree, so it keeps its scroll when the bar comes or goes.
            CompositionLocalProvider(LocalBarRoom provides room) { page(Modifier) }
            if (keeper != null && reading != null) {
                BarOverPage(Modifier.align(Alignment.BottomCenter), onHeight = { barHeight = it }) {
                    ContinueBar(reading, rememberMinutes(reading), LocalAppNavigator.current)
                }
            }
        }
    }
}

/**
 * Puts the bar 8 above the tabs. On Android the tabs end the page, so the page's color fills the gap
 * and goes up behind the bar's round corners, and nothing of the page shows there. Apple's tab bar
 * floats over the page, and so does the bar.
 *
 * @param onHeight hears how much of the page the bar and its gap cover, in pixels.
 */
@Composable
private fun BarOverPage(modifier: Modifier, onHeight: (Int) -> Unit, bar: @Composable () -> Unit) {
    val sides = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)
    val foot = WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom)
    val tabsEndThePage = foot.asPaddingValues().calculateBottomPadding() == GhemotocSpace.none
    val underBar = if (tabsEndThePage) Modifier.fillFoot(pageColor(), GhemotocSpace.small + GhemotocRadii.card) else Modifier
    Column(
        modifier.windowInsetsPadding(foot).fillMaxWidth().onSizeChanged { onHeight(it.height) }.then(underBar),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Box(
            Modifier.windowInsetsPadding(sides).padding(horizontal = GhemotocSpace.pageMargin).widthIn(max = GhemotocSize.columnMax),
        ) { bar() }
        Spacer(Modifier.height(GhemotocSpace.small))
    }
}

/** Fills the lowest [height] with [color], across the whole width and behind what is drawn on it. */
private fun Modifier.fillFoot(color: Color, height: Dp): Modifier = drawBehind {
    val top = size.height - height.toPx()
    drawRect(color, Offset(0f, top), Size(size.width, height.toPx()))
}

/**
 * The bar; the whole of it is one button.
 *
 * @param minutes what the whole chapter takes, or null while that isn't known: the bar then names
 *   only the chapter.
 * @param navigator opens the chapter on this tab.
 */
@Composable
internal fun ContinueBar(reading: ContinueReadingAnswer, minutes: Int?, navigator: AppNavigator) {
    val story = reading.story
    val target = continueTarget(reading.place)
    val facts = placeFacts(story, target, minutes)
    val spokenName = (listOf(stringResource(Res.string.library__continue__buttonLabel, story.title)) + facts).joinToString()
    val shape = RoundedCornerShape(GhemotocRadii.card)
    Row(
        Modifier.fillMaxWidth()
            .clip(shape)
            .background(GhemotocTokens.colors.surfaceBox)
            .clickable(role = Role.Button) { navigator.open(AppRoute.Chapter(story.slug, target.chapterCode, atPlace = true)) }
            .semantics { contentDescription = spokenName }
            .heightIn(min = GhemotocSize.row)
            .padding(horizontal = GhemotocSpace.cardInside, vertical = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        // The name above says it in one sentence, so the words themselves aren't read again.
        BarWords(story, metaLine(*facts.toTypedArray()), Modifier.weight(1f).clearAndSetSemantics { })
        Text(
            stringResource(Res.string.library__continue__button),
            Modifier.clearAndSetSemantics { },
            style = GhemotocText.button,
            color = GhemotocTokens.colors.link,
            maxLines = 1,
            softWrap = false,
        )
    }
}

/** The title over the chapter and the time left: on one line, or on up to two where the text is large. */
@Composable
private fun BarWords(story: StoryCardAnswer, facts: String, modifier: Modifier) {
    Column(modifier) {
        Text(
            story.title.withoutLastWordAlone(),
            style = GhemotocText.label.inLanguage(story.languageCode),
            color = GhemotocTokens.colors.heading,
            maxLines = if (hasLargeText()) 2 else 1,
            overflow = TextOverflow.Ellipsis,
        )
        FactsText(facts, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
    }
}
