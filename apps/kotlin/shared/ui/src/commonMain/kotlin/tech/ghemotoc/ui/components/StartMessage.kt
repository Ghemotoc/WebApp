/*
 * One centered message with its next steps: an empty list, a page that isn't there, or one that did
 * not load (S1-E16-17c; "Middle" on the design boards, the middle part of a StartPage).
 * Who calls it: every empty list, CouldNotLoad, and the pages of a story, chapter or writer that
 * can't be shown.
 * What it calls next: nothing; the screen passes the buttons.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The message.
 *
 * @param title what happened, in a few words; screen readers say it as it appears.
 * @param line what to do about it, or null when the title says enough.
 * @param isWholePage true when nothing else is on the page, which takes a larger title.
 * @param buttons the next steps, the main one first; null when there is nothing to press.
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
    Column(modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(
            title,
            Modifier.widthIn(max = GhemotocSize.widestMessage).semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = if (isWholePage) GhemotocText.titleMessage else GhemotocText.titleEmpty,
            color = colors.heading,
            textAlign = TextAlign.Center,
        )
        if (line != null) {
            Text(
                line,
                Modifier.padding(top = GhemotocSpace.small).widthIn(max = GhemotocSize.widestMessage),
                style = GhemotocText.body,
                color = colors.body,
                textAlign = TextAlign.Center,
            )
        }
        if (buttons != null) {
            Column(
                Modifier.padding(top = GhemotocSpace.wide),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
                content = buttons,
            )
        }
    }
}

/**
 * A page with one message in the middle of the room under the bar. With large text or on a low
 * window it scrolls instead of being cut.
 *
 * @param content the message, a StartMessage or CouldNotLoad.
 */
@Composable
fun StartPage(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    BoxWithConstraints(modifier.fillMaxSize()) {
        val room = maxHeight
        Column(Modifier.verticalScroll(rememberScrollState())) {
            // As tall as the room, so a short message stands in the middle and a long one scrolls.
            Box(Modifier.fillMaxWidth().heightIn(min = room), contentAlignment = Alignment.Center) {
                Box(Modifier.padding(bottom = GhemotocSpace.large)) { PageSection { content() } }
            }
        }
    }
}
