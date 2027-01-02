/*
 * Two page templates on plain paper: a short form, and one message (S1-E16-21; "FormPage" and
 * "StartPage" on the design boards of 23 Dec 2026).
 * Who calls it: Log in, Join free, the age check and the request to a parent.
 * What it calls next: ScreenTopBar for Back, StartPage for the message in the middle.
 *
 * They decide the width, the margins, where the title stands and the gaps, so a screen brings only
 * its words, fields and buttons.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.platform.OnSystemBack
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * A short form: its title in the middle, one column of fields under it, the buttons after the last
 * field. It scrolls, and stays clear of the keyboard.
 *
 * @param title what the page is for, in a few words.
 * @param line what the person needs to know before the first field, or null.
 * @param onBack goes back one step inside the screen; null when Back leaves the screen.
 */
@Composable
fun FormPage(
    title: String,
    modifier: Modifier = Modifier,
    line: String? = null,
    onBack: (() -> Unit)? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    // Large text needs the whole width of a phone.
    val widest = if (hasLargeText()) GhemotocSize.widestForm else GhemotocSize.widestMessage
    PaperPage(modifier, onBack) {
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = GhemotocSpace.pageMargin)
                .padding(top = GhemotocSpace.small, bottom = GhemotocSpace.section),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Column(Modifier.widthIn(max = widest).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                FormTitle(title, line)
                content()
            }
        }
    }
}

/** The title and the line under it, centered. */
@Composable
private fun FormTitle(title: String, line: String?) {
    val colors = GhemotocTokens.colors
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(
            title,
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titlePage.centered(),
            color = colors.heading,
        )
        if (line != null) Text(line, Modifier.fillMaxWidth(), style = GhemotocText.body.centered(), color = colors.body)
    }
}

/**
 * One message in the middle of the page with its next steps.
 *
 * @param line what to do about it, or null when the title says enough.
 * @param note a small line under the buttons, or null.
 * @param onBack goes back one step inside the screen; null when Back leaves the screen.
 * @param hasBack false for a page that takes the place of every other.
 * @param buttons the next steps, the main one first; null when there is nothing to press.
 */
@Composable
fun MessagePage(
    title: String,
    modifier: Modifier = Modifier,
    line: String? = null,
    note: String? = null,
    onBack: (() -> Unit)? = null,
    hasBack: Boolean = true,
    buttons: (@Composable ColumnScope.() -> Unit)? = null,
) {
    PaperPage(modifier, onBack, hasBack) {
        StartPage {
            StartMessage(title, line, isWholePage = true) {
                buttons?.invoke(this)
                if (note != null) SmallLine(note)
            }
        }
    }
}

/** A small line, such as when another code can be sent: in the middle, or at the left under a message. */
@Composable
fun SmallLine(text: String, modifier: Modifier = Modifier) {
    val startsLeft = LocalButtonPlace.current.startsLeft
    Box(modifier.fillMaxWidth(), contentAlignment = if (startsLeft) Alignment.CenterStart else Alignment.Center) {
        Text(
            text,
            Modifier.widthIn(max = GhemotocSize.widestMessage),
            style = if (startsLeft) GhemotocText.meta else GhemotocText.meta.centered(),
            color = GhemotocTokens.colors.meta,
        )
    }
}

/** Paper from edge to edge with only Back at its top; the page's title stands on the page itself. */
@Composable
private fun PaperPage(modifier: Modifier, onBack: (() -> Unit)?, hasBack: Boolean = true, content: @Composable () -> Unit) {
    // safeDrawing counts the open keyboard too, so the field being typed in stays in view.
    val belowTheBar = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)
    val paper = GhemotocTokens.colors.paper
    if (onBack != null) OnSystemBack(onBack)
    Column(modifier.fillMaxSize().background(paper)) {
        StatusBarStrip(paper)
        if (hasBack && LocalDrawsBackButton.current) ScreenTopBar(background = paper, onBack = onBack)
        Box(Modifier.weight(1f).fillMaxWidth().windowInsetsPadding(belowTheBar)) { content() }
    }
}
