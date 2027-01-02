/*
 * A page with nothing on it yet: big words at the top, and the buttons at the foot, near the thumb
 * (S1-E16-80; Robert, 1 Jan 2027: "big words is my favorite", "we should be putting the buttons maybe a
 * bit more down"). The one template of Log in, Library, a shelf, What you follow, Write, a forum,
 * Messages, Notifications and a class's stories, so the words stand at the same height on each.
 * Who calls it: those pages, inside a ListPage or a PushedPage without margins.
 * What it calls next: BigHeadline for the words, ButtonGroup for the buttons, TakesEmptyPageColor.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The page. With large text or on a low window it scrolls, and the buttons follow 24 under the words.
 *
 * @param headline the big words; a line break in the text parts its lines, and the last one is raspberry.
 * @param line what to do, or null when the buttons say it.
 * @param isUnderTabs true where tabs already stand over this page, as in the Inbox.
 * @param above the page's own tabs, such as the Library's; their room stays empty on a page without them.
 * @param links LinkButtons under the words, in PageLinks.
 * @param buttons a ButtonGroup for the foot, or null when there is nothing to press.
 */
@Composable
internal fun EmptyPage(
    headline: String,
    line: String? = null,
    isUnderTabs: Boolean = false,
    above: (@Composable () -> Unit)? = null,
    links: (@Composable ColumnScope.() -> Unit)? = null,
    buttons: (@Composable () -> Unit)? = null,
) {
    TakesEmptyPageColor()
    val sides = Modifier
        .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
        .padding(horizontal = emptyPageEdge())
    BoxWithConstraints(Modifier.fillMaxSize()) {
        // At least as tall as the room; what is left over goes between the words and the buttons.
        Column(
            Modifier.verticalScroll(rememberScrollState()).heightIn(min = maxHeight),
            verticalArrangement = Arrangement.SpaceBetween,
        ) {
            Column {
                if (!isUnderTabs) TabsRoom(above)
                Words(headline, line, links, sides.padding(top = roomOverWords()))
            }
            Column {
                if (buttons != null) FootButtons(sides, buttons)
                // Apple's tabs float over the page, and so does the Continue bar (S1-E16-79).
                Spacer(Modifier.windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom)).height(LocalBarRoom.current))
            }
        }
    }
}

/** The place of a page's tabs, also where it has none, so the words never jump from tab to tab. */
@Composable
internal fun TabsRoom(tabs: (@Composable () -> Unit)?) {
    Box(Modifier.fillMaxWidth().heightIn(min = GhemotocSize.emptyPageTabs)) { tabs?.invoke() }
}

/** From the tabs' place to the first line: less on a low phone. */
@Composable
internal fun roomOverWords(): Dp =
    if (windowSize().height < GhemotocFixed.emptyPageTallFrom) GhemotocSpace.emptyPageTopLow else GhemotocSpace.emptyPageTop

/** The margin the words, the links and the buttons share: less on a narrow phone. */
@Composable
private fun emptyPageEdge(): Dp =
    if (windowSize().width < GhemotocFixed.emptyPageWideFrom) GhemotocSpace.emptyPageEdgeNarrow else GhemotocSpace.emptyPageEdge

/** The big words, the small line and the links. */
@Composable
private fun Words(headline: String, line: String?, links: (@Composable ColumnScope.() -> Unit)?, modifier: Modifier) {
    Column(modifier.fillMaxWidth()) {
        BigHeadline(headline)
        if (line != null) {
            Text(
                line,
                Modifier.padding(top = GhemotocSpace.emptyPageLine).widthIn(max = GhemotocSize.columnMax),
                style = GhemotocText.body,
                color = GhemotocTokens.colors.meta,
            )
        }
        links?.invoke(this)
    }
}

/** The buttons, 16 over the tabs or the Continue bar on a phone. */
@Composable
private fun FootButtons(sides: Modifier, buttons: @Composable () -> Unit) {
    CompositionLocalProvider(LocalButtonPlace provides ButtonPlace.PageFoot) {
        Box(sides.fillMaxWidth().padding(top = GhemotocSpace.section, bottom = GhemotocSpace.emptyPageFoot)) { buttons() }
    }
}

/**
 * Small links under the words of a page, such as Write's way to the writing guides. Each is 48 high to the
 * finger, so their words stand 32 apart and the touch areas never overlap.
 *
 * @param links LinkButtons.
 */
@Composable
internal fun PageLinks(links: @Composable ColumnScope.() -> Unit) {
    Column(
        Modifier.padding(top = GhemotocSpace.emptyPageLinks),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
        content = links,
    )
}
