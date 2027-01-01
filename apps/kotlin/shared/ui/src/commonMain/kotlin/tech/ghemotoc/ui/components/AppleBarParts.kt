/*
 * Hands a page's title and buttons to Apple's own bar instead of drawing them in a row of their own
 * under Apple's Back button (S1-E16-56).
 * Who calls it: ScreenTopBar and PageTitle for the whole bar; InboxButton, IconButton, TextSettingsButton, BarLink and
 * BarMainButton for one button each.
 * What it calls next: AppleBar, which the iPhone bridge passes on to NavigationHost.swift.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import tech.ghemotoc.ui.navigation.AppleBar
import tech.ghemotoc.ui.navigation.AppleBarButton
import tech.ghemotoc.ui.navigation.AppleBarTitle
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Set around the buttons of a bar that Apple draws; null everywhere else, where a button draws itself. */
internal val LocalAppleBarButtons = staticCompositionLocalOf<AppleBar?> { null }

/**
 * A page's bar in Apple's hands. It takes no height here: Apple's bar already stands above the page.
 *
 * @param title what stands in its middle, or null.
 * @param buttons the page's buttons. Their menus still open here, right under Apple's buttons.
 */
@Composable
internal fun InAppleBar(bar: AppleBar, title: AppleBarTitle?, buttons: @Composable RowScope.() -> Unit) {
    val owner = remember { Any() }
    DisposableEffect(bar, title) {
        bar.show(owner, title)
        onDispose { bar.takeAway(owner) }
    }
    val edges = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)
    Row(
        Modifier.fillMaxWidth().windowInsetsPadding(edges).padding(horizontal = GhemotocSpace.pageMargin),
        Arrangement.End,
    ) {
        CompositionLocalProvider(LocalAppleBarButtons provides bar) { buttons() }
    }
}

/**
 * One button in Apple's bar. Here it leaves only a spot without height, which keeps the buttons in
 * their order and gives its menu a place to hang from.
 *
 * @param icon the icon's name, or null for a button in words.
 * @param badge the number on it, or null.
 */
@Composable
internal fun AppleBarSpot(
    bar: AppleBar,
    icon: String?,
    spokenName: String,
    onPress: () -> Unit,
    words: String = spokenName,
    isMain: Boolean = false,
    isResting: Boolean = false,
    badge: String? = null,
) {
    val place = remember(bar) { bar.newPlace() }
    // After each drawing, so that the bar always has the newest words and the newest thing to do.
    SideEffect { bar.put(AppleBarButton(place, icon, words, spokenName, isMain, isResting, badge), onPress) }
    DisposableEffect(bar, place) { onDispose { bar.remove(place) } }
    Spacer(Modifier.width(GhemotocFixed.line).onGloballyPositioned { bar.startsAt(place, it.positionInRoot().x) })
}

/** Content that lies over the page or beside it: it draws its own bar, whatever the page does. */
@Composable
internal fun WithOwnBar(content: @Composable () -> Unit) =
    CompositionLocalProvider(LocalAppleBar provides null, LocalAppleBarButtons provides null, content = content)
