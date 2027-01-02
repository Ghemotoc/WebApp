/*
 * The closed menu of a tablet: a rail of icons with their names under them (S1-E16-18g and 53).
 * Who calls it: SideMenuBar.
 * What it calls next: the same icons and names as the open menu.
 *
 * The pages stand at the top in their pairs; Settings, the account and Log out at the foot.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.text
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.intl.Locale
import androidx.compose.ui.text.style.Hyphens
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.inbox.InboxBadge
import tech.ghemotoc.ui.menu.MenuFootState
import tech.ghemotoc.ui.menu.openMenuPlace
import tech.ghemotoc.ui.menu.rememberLogOut
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.TopLevelDestination
import tech.ghemotoc.ui.profile.PersonCircle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__heading
import tech.ghemotoc.ui.resources.common__nav__logOut
import tech.ghemotoc.ui.resources.common__nav__logOutFailed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_TAB_NAME_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit

/** The rail. On a low window its foot doesn't stand at the bottom: the whole rail scrolls. */
@Composable
internal fun ColumnScope.NarrowMenu(
    openPage: MenuPage?,
    state: SideMenuState,
    foot: MenuFootState,
    onPageTapped: (MenuPage) -> Unit,
    onSettings: () -> Unit,
) {
    // The words grow less than other text: the menu stays narrow (Sasha, 23 Dec 2026).
    WithTextLimit(LARGEST_TAB_NAME_SCALE) {
        val pairs = menuPairsFor(state.isVisitor)
        val profileName = tabLabel(TopLevelDestination.Profile, state.isVisitor)
        // Every name has one size, as the tabs of a phone do. "Gemeinsam" needs nearly the whole width.
        val names = pairs.flatten().map { menuPageName(it) } + profileName
        val nameSize = tabNameSize(names, GhemotocSize.menuNarrow - GhemotocSpace.tiny * 2)
        BoxWithConstraints(Modifier.weight(1f)) {
            Column(
                Modifier.verticalScroll(rememberScrollState()).heightIn(min = maxHeight).padding(bottom = GhemotocSpace.small),
                Arrangement.SpaceBetween,
            ) {
                Column(Modifier.selectableGroup(), Arrangement.spacedBy(GhemotocSpace.tiny)) {
                    pairs.forEachIndexed { index, pair ->
                        if (index > 0) Spacer(Modifier.height(GhemotocSpace.tiny))
                        pair.forEach { NarrowMenuRow(it, it == openPage, state.inboxCount ?: 0, nameSize) { onPageTapped(it) } }
                    }
                }
                NarrowFoot(foot, profileName, nameSize, { onPageTapped(MenuPage.Profile) }, onSettings)
            }
        }
    }
}

/** Settings, the account and Log out. A visitor has "Log in" and nothing to log out of. */
@Composable
private fun NarrowFoot(foot: MenuFootState, profileName: String, nameSize: TextUnit, openProfile: () -> Unit, openSettings: () -> Unit) {
    val logOut = rememberLogOut()
    val ink = GhemotocTokens.colors.heading
    Column(Modifier.padding(top = GhemotocSpace.small), Arrangement.spacedBy(GhemotocSpace.tiny)) {
        if (logOut.hasFailed) ProblemLine(stringResource(Res.string.common__nav__logOutFailed), Modifier.padding(horizontal = GhemotocSpace.small))
        NarrowRow(stringResource(Res.string.account__settings__heading), nameSize, Modifier.clickable(role = Role.Button, onClick = openSettings)) {
            AppIcon(GhemotocIcons.Settings, spokenName = null, tint = ink)
        }
        val account = foot.account
        NarrowRow(
            profileName,
            nameSize,
            Modifier.selectable(foot.isProfileOpen, role = Role.Tab, onClick = openProfile),
            isOpenPage = foot.isProfileOpen,
        ) {
            when {
                foot.isVisitor -> AppIcon(GhemotocIcons.LogIn, spokenName = null, tint = if (foot.isProfileOpen) GhemotocTokens.colors.link else ink)
                account == null -> MenuIcon(MenuPage.Profile, foot.isProfileOpen)
                else -> PersonCircle(account.shownName, account.handle.orEmpty(), account.initialsColour, GhemotocSize.iconLarge)
            }
        }
        if (!foot.isVisitor) {
            NarrowRow(
                stringResource(Res.string.common__nav__logOut),
                nameSize,
                Modifier.clickable(enabled = !logOut.isBusy, role = Role.Button, onClick = logOut::logOut),
            ) { AppIcon(GhemotocIcons.LogOut, spokenName = null, tint = ink) }
        }
    }
}

/** A page: its icon on the chip, and its name under it. */
@Composable
private fun NarrowMenuRow(page: MenuPage, isOpenPage: Boolean, inboxCount: Int, nameSize: TextUnit, onTap: () -> Unit) {
    val press = Modifier.selectable(isOpenPage, role = Role.Tab, onClick = onTap).menuRowName(page, inboxCount)
    NarrowRow(menuPageName(page), nameSize, press, isOpenPage, count = if (page == MenuPage.Inbox) inboxCount else 0) {
        MenuIcon(page, isOpenPage)
    }
}

/**
 * One place on the rail.
 *
 * @param press what a tap does and what a screen reader calls it.
 * @param count the number on the icon; 0 shows none.
 */
@Composable
private fun NarrowRow(
    name: String,
    nameSize: TextUnit,
    press: Modifier,
    isOpenPage: Boolean = false,
    count: Int = 0,
    icon: @Composable () -> Unit,
) {
    Column(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(GhemotocRadii.nav)).then(press).heightIn(min = GhemotocSize.menuNarrowRow),
        Arrangement.spacedBy(GhemotocSpace.hairline, Alignment.CenterVertically),
        Alignment.CenterHorizontally,
    ) {
        Box(Modifier.size(GhemotocSize.menuMarkWidth, GhemotocSize.menuMark).openMenuPlace(isOpenPage, CircleShape), Alignment.Center) {
            icon()
            InboxBadge(count, Modifier.align(Alignment.TopEnd))
        }
        Text(
            if (Locale.current.language == "ro") name.withRomanianBreaks() else name,
            // A screen reader gets the name without the hidden hyphens.
            Modifier.padding(horizontal = GhemotocSpace.tiny).clearAndSetSemantics { text = AnnotatedString(name) },
            fontSize = nameSize,
            // "Einstellungen" and "Cerrar sesión" are wider than the rail: they go on, with a hyphen inside a word.
            style = GhemotocText.tabName.copy(hyphens = Hyphens.Auto, lineBreak = LineBreak.Paragraph),
            textAlign = TextAlign.Center,
            color = GhemotocTokens.colors.heading,
            maxLines = NAME_LINES,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

/** Between two consonants that stand between vowels, unless the second one is l or r, which starts the next part with the first. */
private val romanianBreak = Regex("(?<=[aeiouăâî][bcdfghjklmnpqrsștțvwxz])(?=[bcdfghjkmnpqsștțvwxz][aeiouăâî])", RegexOption.IGNORE_CASE)

/**
 * The name with a hidden hyphen where a long word may go on in the next line: "Conec-" and "tează-te". Android
 * knows these places for German, French and others, and not for Romanian.
 */
private fun String.withRomanianBreaks(): String = replace(romanianBreak, "\u00AD")

/** The most lines a name takes. */
private const val NAME_LINES = 2
