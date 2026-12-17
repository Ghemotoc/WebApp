/*
 * Where the Android frame gets each tab's name and icon (APPS-ANDROID-1).
 * Who calls it: PhoneFrame's bottom bar.
 * What it calls next: the generated texts in :shared:ui (APPS-2b, Res in tech.ghemotoc.ui.resources),
 * Romanian by default and English in values-en, following the app language.
 *
 * The words are generated from src/locales, never typed here (CLAUDE.md rule 4); each tab's
 * resource is the one named by TopLevelDestination.labelKey (file__key path). The icons come with
 * APPS-2c: until then each tab shows an empty 24 dp space. When APPS-2c merges, TabIcon draws
 * Icon(GhemotocIcons.<Tab>, contentDescription = null) and nothing else changes.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.common__nav__home
import tech.ghemotoc.ui.resources.common__nav__library
import tech.ghemotoc.ui.resources.common__nav__write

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
    // Until APPS-2c: an empty space the size of a Material icon, keyed by destination.iconName later.
    Spacer(modifier = Modifier.size(24.dp))
}
