/*
 * Where the Android frame gets each tab's name and icon (APPS-ANDROID-1).
 * Who calls it: PhoneFrame's bottom bar.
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
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.common__nav__home
import tech.ghemotoc.ui.resources.common__nav__library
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
 * The tab's line icon. Decorative: the label beside it names the tab for TalkBack.
 *
 * @param destination the tab.
 */
@Composable
fun TabIcon(destination: TopLevelDestination) {
    // contentDescription is null on purpose: TalkBack reads the label, not the picture.
    Icon(imageVector = tabIconVector(destination), contentDescription = null)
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
