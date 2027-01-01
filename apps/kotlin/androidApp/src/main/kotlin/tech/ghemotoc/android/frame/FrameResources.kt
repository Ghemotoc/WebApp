/*
 * Where the Android frame gets the name and icon of each tab and of each page of a tablet's menu
 * (APPS-ANDROID-1; S1-E16-18g).
 * Who calls it: PhoneBottomBar and SideMenuBar.
 * What it calls next: the generated texts in :shared:ui (APPS-2b, Res in tech.ghemotoc.ui.resources),
 * English by default and a folder for each other language, following the app language.
 *
 * The words are generated from src/locales, never typed here (CLAUDE.md rule 4); each tab's
 * resource is the one named by TopLevelDestination.labelKey (file__key path). The icons are the
 * line icons generated from the website's SVG files (APPS-2c, GhemotocIcons; CLAUDE.md rule 16),
 * drawn in the bar's content colour.
 */
package tech.ghemotoc.android.frame

import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.vector.ImageVector
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.common__nav__home
import tech.ghemotoc.ui.resources.common__nav__inbox
import tech.ghemotoc.ui.resources.common__nav__library
import tech.ghemotoc.ui.resources.common__nav__search
import tech.ghemotoc.ui.resources.common__nav__together
import tech.ghemotoc.ui.resources.common__nav__write
import tech.ghemotoc.ui.theme.GhemotocIcons

/**
 * The generated text resource for a tab's name.
 *
 * @param destination the tab.
 * @return the resource named after the tab's locale key (common:nav.home -> common__nav__home).
 */
fun tabLabelResource(destination: TopLevelDestination): StringResource = when (destination) {
    TopLevelDestination.Home -> Res.string.common__nav__home
    TopLevelDestination.Library -> Res.string.common__nav__library
    TopLevelDestination.Write -> Res.string.common__nav__write
    TopLevelDestination.Profile -> Res.string.account__settings__groups__profile
}

/**
 * The tab's name under its icon, which is also what TalkBack reads.
 *
 * @param destination the tab.
 * @return the name in the app's language.
 */
@Composable
fun tabLabel(destination: TopLevelDestination): String = stringResource(tabLabelResource(destination))

/**
 * The tab's icon: filled while the tab is open. Decorative: the label beside it names the tab for TalkBack.
 *
 * @param destination the tab.
 */
@Composable
fun TabIcon(destination: TopLevelDestination, isOpen: Boolean) {
    // contentDescription is null on purpose: TalkBack reads the label, not the picture.
    Icon(if (isOpen) filledTabIcon(destination) else tabIconVector(destination), contentDescription = null)
}

/**
 * The generated line icon for a tab (the one named by TopLevelDestination.iconName).
 *
 * @param destination the tab.
 * @return the icon drawing.
 */
fun tabIconVector(destination: TopLevelDestination): ImageVector = when (destination) {
    TopLevelDestination.Home -> GhemotocIcons.Home
    TopLevelDestination.Library -> GhemotocIcons.Library
    TopLevelDestination.Write -> GhemotocIcons.Write
    TopLevelDestination.Profile -> GhemotocIcons.Profile
}

/** The same drawing, filled: the mark of the open tab beside its color (S1-E16-51). */
private fun filledTabIcon(destination: TopLevelDestination): ImageVector = when (destination) {
    TopLevelDestination.Home -> GhemotocIcons.HomeFilled
    TopLevelDestination.Library -> GhemotocIcons.LibraryFilled
    TopLevelDestination.Write -> GhemotocIcons.WriteFilled
    TopLevelDestination.Profile -> GhemotocIcons.PersonFilled
}

/** The name of a page in a tablet's menu; the four tabs have the same one as in the bar. */
@Composable
fun menuPageName(page: MenuPage): String = when (page) {
    MenuPage.Search -> stringResource(Res.string.common__nav__search)
    MenuPage.Inbox -> stringResource(Res.string.common__nav__inbox)
    MenuPage.Together -> stringResource(Res.string.common__nav__together)
    else -> tabLabel(checkNotNull(page.tab))
}

/**
 * The icon of a page in a tablet's menu; the four tabs have the same one as in the bar.
 *
 * @param isOpen the page is open, so its icon is filled. A magnifying glass has nothing to fill.
 */
fun menuPageIcon(page: MenuPage, isOpen: Boolean): ImageVector = when (page) {
    MenuPage.Search -> GhemotocIcons.Search
    MenuPage.Inbox -> if (isOpen) GhemotocIcons.MessagesFilled else GhemotocIcons.Messages
    MenuPage.Together -> if (isOpen) GhemotocIcons.PeopleFilled else GhemotocIcons.People
    else -> checkNotNull(page.tab).let { if (isOpen) filledTabIcon(it) else tabIconVector(it) }
}
