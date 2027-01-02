/*
 * One centered message with its next steps: an empty list, a page that isn't there, or one that did
 * not load (S1-E16-17c; "Middle" on the design boards, the middle part of a StartPage). An empty page of
 * one of the app's places has the place's icon on a tile over the words (S1-E16-54).
 * Who calls it: every empty list, CouldNotLoad, and the pages of a story, chapter or writer that
 * can't be shown.
 * What it calls next: nothing; the screen passes the buttons.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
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
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.stories.withoutLastWordAlone
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How long the last two words of the line may be together, so that no short word stands alone under it. */
private const val LONGEST_PAIR_IN_LINE = 12

/**
 * The message.
 *
 * @param title what happened, in a few words; screen readers say it as it appears.
 * @param line what to do about it, or null when the title says enough.
 * @param isWholePage true when nothing else is on the page, which takes a larger title.
 * @param tile the icon of the place this page belongs to, such as GhemotocIcons.Library; null on a page
 *   that failed to open, an invite, and a page inside a story. It is decoration: nobody reads it aloud.
 * @param buttons the next steps, the main one first; null when there is nothing to press. On an empty page
 *   they stand under each other with one width.
 */
@Composable
fun StartMessage(
    title: String,
    line: String? = null,
    modifier: Modifier = Modifier,
    isWholePage: Boolean = false,
    tile: ImageVector? = null,
    buttons: (@Composable ColumnScope.() -> Unit)? = null,
) {
    val colors = GhemotocTokens.colors
    // The largest text needs the whole width, or a line holds two words.
    val widest = if (hasLargeText()) GhemotocSize.widestForm else GhemotocSize.widestMessage
    Column(modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        if (tile != null) PlaceTile(tile)
        Text(
            title,
            Modifier.widthIn(max = widest).semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = (if (isWholePage) GhemotocText.titleMessage else GhemotocText.titleEmpty).centered(),
            color = colors.heading,
        )
        if (line != null) {
            Text(
                line.withoutLastWordAlone(LONGEST_PAIR_IN_LINE),
                Modifier.padding(top = GhemotocSpace.small).widthIn(max = widest),
                style = GhemotocText.body.centered(),
                color = colors.body,
            )
        }
        if (buttons != null) {
            CompositionLocalProvider(LocalIsInEmptyPage provides !isWholePage) {
                Column(
                    Modifier.padding(top = GhemotocSpace.section),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
                    content = buttons,
                )
            }
        }
    }
}

/** True under the words of an empty page, where ButtonGroup puts its buttons under each other, 240 wide. */
internal val LocalIsInEmptyPage = staticCompositionLocalOf { false }

/** The place's own icon on a tile. */
@Composable
private fun PlaceTile(icon: ImageVector) {
    Box(
        Modifier
            .padding(bottom = GhemotocSpace.medium)
            .size(GhemotocSize.messageTile)
            .background(GhemotocTokens.colors.surfaceBox, RoundedCornerShape(GhemotocRadii.card)),
        contentAlignment = Alignment.Center,
    ) { AppIcon(icon, spokenName = null, tint = GhemotocTokens.colors.heading) }
}

/** Rows that belong to an empty page, in one box under its buttons (S1-E16-54). @param rows SettingRows, the last one in LastRow. */
@Composable
internal fun RowsUnderMessage(rows: @Composable ColumnScope.() -> Unit) {
    Column(
        Modifier
            .padding(top = GhemotocSpace.section)
            .widthIn(max = if (hasLargeText()) GhemotocSize.widestForm else GhemotocSize.messageRows)
            .fillMaxWidth()
            .background(GhemotocTokens.colors.surfaceBox, RoundedCornerShape(GhemotocRadii.card))
            .padding(horizontal = GhemotocSpace.cardInside, vertical = GhemotocSpace.tiny),
        content = rows,
    )
}

/**
 * A page with one message in the middle of the free room: under the bar at the top, and over the tabs and
 * the Continue bar at the foot. With large text or on a low
 * window it scrolls instead of being cut, and starts 24 under what is above it.
 *
 * @param isInMargins true where the page around it already keeps the margins, as a PushedPage does.
 * @param startsWithLine true when [above] is a LineUnderBar.
 * @param above what the page shows first, such as the Library's tabs; it scrolls with the message.
 * @param content the message, a StartMessage or CouldNotLoad.
 */
@Composable
fun StartPage(
    modifier: Modifier = Modifier,
    isInMargins: Boolean = false,
    startsWithLine: Boolean = false,
    above: @Composable () -> Unit = {},
    content: @Composable () -> Unit,
) {
    val room = if (startsWithLine) roomUnderAppleTitle() else GhemotocSpace.none
    BoxWithConstraints(modifier.beginsHigher(room).fillMaxSize()) {
        // At least as tall as the room. What is left over goes half above the message and half under it.
        Column(
            Modifier.verticalScroll(rememberScrollState()).heightIn(min = maxHeight).padding(top = room),
            verticalArrangement = Arrangement.SpaceBetween,
        ) {
            Box(Modifier.fillMaxWidth()) { above() }
            Box(Modifier.fillMaxWidth().padding(vertical = GhemotocSpace.section), contentAlignment = Alignment.Center) {
                if (isInMargins) content() else PageSection(top = GhemotocSpace.none) { content() }
            }
            // What the bars over the page's foot cover isn't room: Apple's tabs float over the page (S1-E16-79).
            // Android's tabs end the page, and a page that kept clear of the bars itself adds nothing here.
            Spacer(Modifier.windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom)).height(LocalBarRoom.current))
        }
    }
}
