/*
 * The bar at the top of a pushed screen: Back, the title and the screen's buttons (APPS-HUB-2; the
 * canvas's .tb bar, boards B01 and B26b).
 * Who calls it: the story screens, and later every screen opened on top of a tab.
 * What it calls next: CenteredBar on a phone, LocalAppNavigator for Back; on iPhone Apple's bar has Back already.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__back
import tech.ghemotoc.ui.resources.appStory__moreOptions
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_BAR_TITLE_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit
import tech.ghemotoc.ui.theme.isPhoneWindow

/**
 * The bar.
 *
 * @param title the screen's name, or null when the page below starts with it.
 * @param subtitle a small line under the title, such as the story it belongs to.
 * @param titleLanguage the language [title] is in, or null for the app's own.
 * @param background the bar's colour; the lilac of the status bar (white on a wide one) unless the
 *   page has its own.
 * @param onBack goes back one step inside the screen; null for leaving the screen.
 * @param buttons icon buttons at the end of the bar.
 */
@Composable
fun ScreenTopBar(
    title: String? = null,
    subtitle: String? = null,
    titleLanguage: String? = null,
    background: Color = plainBarColour(),
    onBack: (() -> Unit)? = null,
    buttons: @Composable RowScope.() -> Unit = {},
) {
    val drawsBack = LocalDrawsBackButton.current
    val bar = Modifier
        .fillMaxWidth()
        .background(background)
        .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
    if (isPhoneWindow()) {
        // Two times its size would cut nearly every name after a word or two, and a button in words
        // such as Publish would be taller than the bar.
        val end: @Composable RowScope.() -> Unit = { WithTextLimit(LARGEST_BAR_TITLE_SCALE) { buttons() } }
        CenteredBar(bar, start = { if (drawsBack) BackButton(onBack) }, end = end) {
            if (title != null) WithTextLimit(LARGEST_BAR_TITLE_SCALE) { BarTitle(title, subtitle, titleLanguage, isCentered = true) }
        }
        return
    }
    Row(
        bar.heightIn(min = GhemotocSize.bar).padding(horizontal = GhemotocSpace.tiny),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (drawsBack) BackButton(onBack)
        // With no Back button in front, the title starts on the page's own margin.
        Box(Modifier.weight(1f).padding(start = if (drawsBack) GhemotocSpace.tiny else GhemotocSpace.medium)) {
            if (title != null) BarTitle(title, subtitle, titleLanguage, isCentered = false)
        }
        buttons()
    }
}

/** Android's Back; on iPhone Apple's bar has it. */
@Composable
private fun BackButton(onBack: (() -> Unit)?) {
    val navigator = LocalAppNavigator.current
    IconButton(GhemotocIcons.ArrowLeft, stringResource(Res.string.appStory__back), onClick = onBack ?: navigator::back)
}

/**
 * The title and the line under it. A long one ends in "…", so the bar never fills the screen;
 * screen readers still read the whole of it.
 *
 * @param isCentered true on a phone, where each takes one line; a tablet has room for two.
 */
@Composable
private fun BarTitle(title: String, subtitle: String?, language: String?, isCentered: Boolean) {
    val lines = if (isCentered) 1 else WIDE_TITLE_LINES
    val style = if (subtitle == null) GhemotocText.titleBar else GhemotocText.titleBarWithLine
    Column(
        Modifier.padding(vertical = GhemotocSpace.small),
        horizontalAlignment = if (isCentered) Alignment.CenterHorizontally else Alignment.Start,
    ) {
        Text(
            title,
            modifier = Modifier.semantics { heading() },
            style = style.inLanguage(language),
            color = GhemotocTokens.colors.heading,
            maxLines = lines,
            overflow = TextOverflow.Ellipsis,
        )
        if (subtitle != null) {
            Text(
                subtitle,
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
                maxLines = lines,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

/** The most lines the title and the line under it take each on a tablet. */
private const val WIDE_TITLE_LINES = 2

/** A bar's button in words, such as "Save"; the words end on the page's margin. */
@Composable
fun BarLink(text: String, onClick: () -> Unit) {
    // The gap before it keeps a long title off the words. The bar already keeps a tiny one at its edge.
    val room = Modifier.padding(start = GhemotocSpace.small, end = GhemotocSpace.medium - GhemotocSpace.tiny)
    LinkButton(text, onClick, room)
}

/**
 * The button that opens a menu: three dots, upright on Android and in a line on iPhone.
 *
 * @param name what a screen reader says; a row's own menu names its row.
 */
@Composable
fun MoreOptionsButton(name: String = stringResource(Res.string.appStory__moreOptions), onClick: () -> Unit) {
    // Only Android's screens draw their own Back button, so that tells the two apart.
    val turn = if (LocalDrawsBackButton.current) 90f else 0f
    Box(Modifier.rotate(turn)) {
        IconButton(GhemotocIcons.More, name, onClick)
    }
}
