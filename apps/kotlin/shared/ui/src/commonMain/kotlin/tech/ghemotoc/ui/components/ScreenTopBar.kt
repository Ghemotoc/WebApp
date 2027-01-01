/*
 * The bar at the top of a pushed screen: Back, the title and the screen's buttons (APPS-HUB-2; the
 * canvas's .tb bar, boards B01 and B26b).
 * Who calls it: the story screens, and later every screen opened on top of a tab.
 * What it calls next: CenteredBar, LocalAppNavigator for Back. On iPhone and iPad InAppleBar, which hands
 * the title and the buttons to Apple's own bar, where Back is already (S1-E16-56).
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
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
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.AppleBarTitle
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.navigation.LocalIsMenuPage
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.navigation.TakesClockStrip
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__back
import tech.ghemotoc.ui.resources.appStory__moreOptions
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_BAR_TITLE_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit

/**
 * The bar.
 *
 * @param title the screen's name, or null when the page below starts with it.
 * @param subtitle a small line under the title, such as the story it belongs to.
 * @param titleLanguage the language [title] is in, or null for the app's own.
 * @param background a page's own color for its bar; null for the quiet bar most pages have.
 * @param titleStyle how the title is set; a chapter's name is in the letters of the buttons (board B05).
 * @param onBack goes back one step inside the screen; null for leaving the screen.
 * @param buttons icon buttons at the end of the bar.
 */
@Composable
fun ScreenTopBar(
    title: String? = null,
    subtitle: String? = null,
    titleLanguage: String? = null,
    background: Color? = null,
    titleStyle: TextStyle = if (subtitle == null) GhemotocText.titleBar else GhemotocText.titleBarWithLine,
    onBack: (() -> Unit)? = null,
    buttons: @Composable RowScope.() -> Unit = {},
) {
    val appleBar = LocalAppleBar.current
    if (appleBar != null) {
        val isInButtonLetters = titleStyle == GhemotocText.label
        // The tabs over a place, such as the Inbox or a shelf, say its name already (S1-E16-68).
        val named = title.takeUnless { LocalIsMenuPage.current && LocalSideMenu.current == SideMenu.TabsOnTop }
        InAppleBar(appleBar, named?.let { AppleBarTitle(it, subtitle, titleLanguage, isInButtonLetters) }, buttons)
        return
    }
    // A page of the side menu has nothing behind it to go back to.
    val drawsBack = LocalDrawsBackButton.current && !LocalIsMenuPage.current
    val bar = Modifier
        .fillMaxWidth()
        .then(if (background == null) Modifier.plainBar() else Modifier.background(background))
        .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
    // Two times its size would cut nearly every name after a word or two, and a button in words
    // such as Publish would be taller than the bar.
    val end: @Composable RowScope.() -> Unit = { WithTextLimit(LARGEST_BAR_TITLE_SCALE) { buttons() } }
    CenteredBar(bar, start = {
        if (drawsBack) BackButton(onBack)
        // Beside a closed list: the button that opens it (S1-E16-33).
        LocalBarLead.current?.invoke()
    }, end = end) {
        if (title != null) WithTextLimit(LARGEST_BAR_TITLE_SCALE) { BarTitle(title, subtitle, titleStyle.inLanguage(titleLanguage)) }
    }
}

/**
 * The bar on a page whose colored head begins at the top of the screen: a story, a writer, a series.
 * On an Android phone the clock stands on the same color (boards B01 and G01). Beside a menu the clock
 * is over the menu too, and on iPhone Apple draws that part.
 */
@Composable
internal fun BandTopBar(color: Color, buttons: @Composable RowScope.() -> Unit) {
    if (LocalDrawsBackButton.current && !hasSideMenu(windowSize())) TakesClockStrip(color, reachesTheFoot = false)
    StatusBarStrip(color)
    ScreenTopBar(background = color, buttons = buttons)
}

/**
 * The room over the first thing in a colored head. Under [BandTopBar] the color starts at the top of the
 * screen, so the bar is that room. Apple's bar has no color of ours: the head begins under it, and
 * without this a cover would touch its edge.
 */
@Composable
fun headTop(): Dp = if (LocalAppleBar.current == null) GhemotocSpace.none else GhemotocSpace.headFoot

/** Android's Back; on iPhone Apple's bar has it. */
@Composable
private fun BackButton(onBack: (() -> Unit)?) {
    val navigator = LocalAppNavigator.current
    IconButton(GhemotocIcons.ArrowLeft, stringResource(Res.string.appStory__back), onClick = onBack ?: navigator::back)
}

/**
 * The title and the line under it, one line each. A long one ends in "…", so the bar never fills the
 * screen; screen readers still read the whole of it.
 */
@Composable
private fun BarTitle(title: String, subtitle: String?, style: TextStyle) {
    Column(
        Modifier.padding(vertical = GhemotocSpace.small),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(
            title,
            modifier = Modifier.semantics { heading() },
            style = style,
            color = GhemotocTokens.colors.heading,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        if (subtitle != null) {
            Text(
                subtitle,
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

/** A bar's button in words, such as "Save"; the words end on the page's margin. */
@Composable
fun BarLink(text: String, onClick: () -> Unit) {
    LocalAppleBarButtons.current?.let { return AppleBarSpot(it, icon = null, text, onClick) }
    // The gap before it keeps a long title off the words. The bar already keeps a tiny one at its edge.
    val room = Modifier.padding(start = GhemotocSpace.small, end = GhemotocSpace.medium - GhemotocSpace.tiny)
    LinkButton(text, onClick, room)
}

/** The one main button of a page, in its bar, such as "Publish". */
@Composable
internal fun BarMainButton(text: String, onClick: () -> Unit) {
    LocalAppleBarButtons.current?.let { return AppleBarSpot(it, icon = null, text, onClick, isMain = true) }
    MainButton(text, onClick, Modifier.padding(start = GhemotocSpace.small), isSmall = true)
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
