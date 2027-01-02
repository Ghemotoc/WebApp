/*
 * One message at the left with its next steps: an empty list, a page that isn't there, or one that did
 * not load (S1-E16-17c; "Middle" on the design boards). Its words start at the left since S1-E16-80
 * (Robert, 1 Jan 2027: "When it comes to text, we align left"). The pages with big words are EmptyPage.
 * Who calls it: lists without a result, CouldNotLoad, and the pages of a story, chapter or writer that
 * can't be shown.
 * What it calls next: nothing; the screen passes the buttons.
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
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.stories.withoutLastWordAlone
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
 * @param buttons the next steps, the main one first; null when there is nothing to press. Under an empty
 *   list they stand under each other with one width.
 */
@Composable
fun StartMessage(
    title: String,
    line: String? = null,
    modifier: Modifier = Modifier,
    isWholePage: Boolean = false,
    buttons: (@Composable ColumnScope.() -> Unit)? = null,
) {
    val colors = GhemotocTokens.colors
    // The largest text needs the whole width, or a line holds two words.
    val widest = if (hasLargeText()) GhemotocSize.widestForm else GhemotocSize.widestMessage
    Column(modifier.fillMaxWidth()) {
        Text(
            title,
            Modifier.widthIn(max = widest).semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = if (isWholePage) GhemotocText.titleMessage else GhemotocText.titleEmpty,
            color = colors.heading,
        )
        if (line != null) {
            Text(
                line.withoutLastWordAlone(LONGEST_PAIR_IN_LINE),
                Modifier.padding(top = GhemotocSpace.small).widthIn(max = widest),
                style = GhemotocText.body,
                color = colors.body,
            )
        }
        if (buttons != null) {
            val place = when {
                !isWholePage -> ButtonPlace.UnderEmptyList
                // In the column of a form they are as wide as the fields before or after this page.
                LocalButtonPlace.current == ButtonPlace.InColumn -> ButtonPlace.InColumn
                else -> ButtonPlace.UnderWholePage
            }
            CompositionLocalProvider(LocalButtonPlace provides place) {
                Column(
                    Modifier.padding(top = GhemotocSpace.section),
                    verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
                    content = buttons,
                )
            }
        }
    }
}

/**
 * A page with one message. Its words start at the height of an EmptyPage's big words, so going from page to
 * page nothing jumps. With large text or on a low window it scrolls instead of being cut.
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
    above: (@Composable () -> Unit)? = null,
    content: @Composable () -> Unit,
) {
    val room = if (startsWithLine) roomUnderAppleTitle() else GhemotocSpace.none
    BoxWithConstraints(modifier.beginsHigher(room).fillMaxSize()) {
        // At least as tall as the room, so the page can be pulled down anywhere.
        Column(Modifier.verticalScroll(rememberScrollState()).heightIn(min = maxHeight).padding(top = room)) {
            TabsRoom(above)
            Box(Modifier.fillMaxWidth().padding(top = roomOverWords(), bottom = GhemotocSpace.section)) {
                if (isInMargins) content() else PageSection(top = GhemotocSpace.none) { content() }
            }
            // What the bars over the page's foot cover isn't room: Apple's tabs float over the page (S1-E16-79).
            // Android's tabs end the page, and a page that kept clear of the bars itself adds nothing here.
            Spacer(Modifier.windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom)).height(LocalBarRoom.current))
        }
    }
}
