/*
 * Where the Android frame gets each tab's name and icon (APPS-ANDROID-1).
 * Who calls it: PhoneFrame's bottom bar.
 * What it calls next: nothing yet.
 *
 * TEMPORARY until APPS-2b (texts) and APPS-2c (icons) merge. The words and icons are generated
 * from src/locales and src/components/icons, never typed here (CLAUDE.md rules 4 and 16). Until
 * then the label is the locale key itself and the icon is an empty 24 dp space, so an unfinished
 * build is obvious. When they merge, this is the only file that changes:
 *   label: stringResource(Res.string.common__nav__home) and so on (tech.ghemotoc.ui.resources)
 *   icon:  Icon(GhemotocIcons.Home, contentDescription = null) (tech.ghemotoc.ui.theme)
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.navigation.TopLevelDestination

/**
 * The tab's name under its icon, which is also what TalkBack reads.
 *
 * @param destination the tab.
 * @return the name in the app's language (for now the locale key, until APPS-2b).
 */
@Composable
fun tabLabel(destination: TopLevelDestination): String = destination.labelKey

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
