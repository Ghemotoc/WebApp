/*
 * What the shared screens know about the menu at the side of a tablet (S1-E16-18g).
 * Who provides it: the Android frame around its screens and the iPad bridge.
 * Who calls it: Home, which leaves out what the menu already shows, and the bars.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.runsOnIphone

/** The menu beside the page. */
enum class SideMenu {
    /** A phone: the tabs stand at the foot. */
    None,

    /** An iPad with its menu closed: Apple's tabs stand at the top and say which page is open. */
    TabsOnTop,

    /** Android's narrow menu: icons with their names under them. */
    Narrow,

    /** The whole menu, with the story to continue at its foot. */
    Open,
    ;

    /** True when Search, Inbox and Together are in the menu, so Home needs no way to them. */
    val hasEveryPage: Boolean get() = this == Narrow || this == Open

    /** True when the menu shows the story to continue. */
    val hasContinue: Boolean get() = this == Open

    /** The room it takes beside the page: Android's panel with 8 on both sides. Apple's menu keeps its own room, so there it takes none. */
    internal val width: Dp
        @Composable get() = when {
            runsOnIphone -> GhemotocSpace.none
            this == Open -> GhemotocSize.menu + GhemotocSpace.small * 2
            this == Narrow -> GhemotocSize.menuNarrow + GhemotocSpace.small * 2
            else -> GhemotocSpace.none
        }
}

/** The menu beside this screen. */
val LocalSideMenu = compositionLocalOf { SideMenu.None }

/** True for a page the menu itself opened: it has no Back button, because nothing is behind it. */
val LocalIsMenuPage = compositionLocalOf { false }
