/*
 * The menu at the left of a tablet: the app's pages in three pairs, the way to close it, and at its
 * foot the story to continue, the account, Settings and Log out (S1-E16-18g and 53; board A01; Robert
 * chose the version that closes, 23 Dec 2026, and the foot, 1 Jan 2027).
 * Who calls it: PhoneFrame.
 * What it calls next: MenuFoot and InboxBadge in :shared:ui.
 *
 * It is a panel with 8 around it. Open it is 248 wide, with names beside the icons. Closed it is a rail
 * of 80 with the names under them, so nobody has to learn an icon.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.collapse
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.expand
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.android.R
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.canOpenSideMenu
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.continuing.ContinueBox
import tech.ghemotoc.ui.inbox.InboxBadge
import tech.ghemotoc.ui.inbox.inboxName
import tech.ghemotoc.ui.menu.MenuFoot
import tech.ghemotoc.ui.menu.MenuFootState
import tech.ghemotoc.ui.menu.openMenuPlace
import tech.ghemotoc.ui.menu.rememberLogOut
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__closeMenu
import tech.ghemotoc.ui.resources.appHome__openMenu
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_TAB_NAME_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit
import tech.ghemotoc.ui.theme.wordmarkStyle

/** The pages, in the pairs they stand in. Profile isn't among them: the account at the foot opens it. */
private val menuPairs = listOf(
    listOf(MenuPage.Home, MenuPage.Search),
    listOf(MenuPage.Library, MenuPage.Write),
    listOf(MenuPage.Inbox, MenuPage.Together),
)

/** The pairs for this person: Inbox and Together are for members. */
internal fun menuPairsFor(isVisitor: Boolean): List<List<MenuPage>> =
    menuPairs.map { pair -> pair.filter { !isVisitor || !it.isForMembers } }.filter { it.isNotEmpty() }

/**
 * What the menu's rows do.
 *
 * @property openPage opens a page, or its first screen when it is open already.
 * @property openSettings opens Settings on the open page, so Back leads to where the person was.
 * @property openShelf opens the shelf with this ID on top of the Library.
 */
internal class MenuActions(val openPage: (MenuPage) -> Unit, val openSettings: () -> Unit, val openShelf: (String) -> Unit)

/**
 * The menu.
 *
 * @param menu open or narrow.
 * @param openPage the page marked as open (menuMarkFor).
 * @param memory opens and closes it.
 * @param actions what its rows do.
 */
@Composable
internal fun SideMenuBar(
    menu: SideMenu,
    openPage: MenuPage?,
    state: SideMenuState,
    memory: SideMenuMemory,
    actions: MenuActions,
) {
    val colors = GhemotocTokens.colors
    val isOpen = menu == SideMenu.Open
    val shape = RoundedCornerShape(GhemotocSize.menuCorner)
    val foot = MenuFootState(state.isVisitor, rememberMenuAccount(openPage), openPage == MenuPage.Profile, state.toContinue)
    // Logged out on a page for members: a visitor starts at Home.
    LaunchedEffect(state.isVisitor, openPage) { if (state.isVisitor && openPage?.isForMembers == true) actions.openPage(MenuPage.Home) }
    // The Scaffold has already kept everything clear of the system bars.
    Column(
        Modifier
            .padding(start = GhemotocSpace.small, end = GhemotocSpace.small, bottom = GhemotocSpace.small)
            .width(if (isOpen) GhemotocSize.menu else GhemotocSize.menuNarrow)
            .fillMaxHeight()
            .clip(shape)
            .background(colors.navGlass)
            .border(GhemotocFixed.line, colors.panelBorder, shape),
    ) {
        MenuHead(isOpen, canTurn = canOpenSideMenu(windowSize()), memory::turn)
        if (isOpen) {
            OpenMenu(openPage, state, foot, actions)
        } else {
            NarrowMenu(openPage, state, foot, actions.openPage, actions.openSettings)
        }
    }
}

/** The pages with their names beside them, over the foot. Large text can make them taller than the window, so they scroll. */
@Composable
private fun ColumnScope.OpenMenu(
    openPage: MenuPage?,
    state: SideMenuState,
    foot: MenuFootState,
    actions: MenuActions,
) {
    // With large text the foot alone would leave the pages no room, so the story scrolls with them.
    val reading = foot.toContinue.takeIf { hasLargeText() }
    val scroll = rememberScrollState()
    val shelves = rememberFittingShelves(state.shelves, scroll)
    // The shelf on screen has its own row, so only that one is marked.
    val markedPage = openPage.takeUnless { shelves.hasOpenRow }
    Column(Modifier.weight(1f).verticalScroll(scroll).padding(horizontal = GhemotocSpace.medium)) {
        Column(Modifier.selectableGroup()) {
            menuPairsFor(state.isVisitor).forEachIndexed { index, pair ->
                if (index > 0) Spacer(Modifier.height(GhemotocSpace.large))
                pair.forEach { OpenMenuRow(it, it == markedPage, state.inboxCount ?: 0) { actions.openPage(it) } }
            }
            MenuShelfGroup(shelves, actions.openShelf)
        }
        if (reading != null) ContinueBox(reading, LocalAppNavigator.current, Modifier.padding(vertical = GhemotocSpace.medium))
    }
    if (hasLargeText()) HorizontalDivider(color = GhemotocTokens.colors.panelBorder)
    MenuFoot(
        if (reading == null) foot else MenuFootState(foot.isVisitor, foot.account, foot.isProfileOpen, toContinue = null),
        rememberLogOut(),
        openProfile = { actions.openPage(MenuPage.Profile) },
        openSettings = actions.openSettings,
        Modifier.padding(start = GhemotocSpace.medium, end = GhemotocSpace.medium, top = GhemotocSpace.small, bottom = GhemotocSpace.medium),
    )
}

/**
 * The cat and the name on an open menu, and the button that closes and opens it.
 *
 * @param canTurn false on a window that has no room for the open menu. The head then stays empty, so the
 *   first page still stands under the page's own bar.
 */
@Composable
private fun MenuHead(isOpen: Boolean, canTurn: Boolean, onTurn: () -> Unit) {
    val turnWords = stringResource(if (isOpen) Res.string.appHome__closeMenu else Res.string.appHome__openMenu)
    Row(
        Modifier.fillMaxWidth().heightIn(min = GhemotocSize.bar).padding(horizontal = GhemotocSpace.tiny),
        horizontalArrangement = if (isOpen) Arrangement.SpaceBetween else Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (isOpen) ProductName(Modifier.weight(1f).padding(start = GhemotocSpace.wide))
        // On the button itself: TalkBack says "expanded" or "collapsed" after its name, from the action it offers.
        val state = Modifier.semantics {
            if (isOpen) collapse { onTurn().let { true } } else expand { onTurn().let { true } }
        }
        if (canTurn) IconButton(GhemotocIcons.SideMenu, turnWords, onTurn, state)
    }
}

/** The cat and the product's name, read as the name alone. */
@Composable
private fun ProductName(modifier: Modifier) {
    val ink = GhemotocTokens.colors.heading
    Row(modifier, Arrangement.spacedBy(GhemotocSpace.small), Alignment.CenterVertically) {
        Icon(
            painterResource(R.drawable.ghemotoc_emblem),
            contentDescription = null,
            Modifier.size(GhemotocSize.menuLogoWidth, GhemotocSize.menuLogo),
            tint = ink,
        )
        // The name is a logo, so it doesn't grow until it is cut.
        WithTextLimit(LARGEST_TAB_NAME_SCALE) { Text(GhemotocBrand.productName, style = wordmarkStyle, color = ink, maxLines = 1) }
    }
}

/** A page in the open menu: its icon, its name and, for the Inbox, how much is new. */
@Composable
private fun OpenMenuRow(page: MenuPage, isOpenPage: Boolean, inboxCount: Int, onTap: () -> Unit) {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.nav)
    Row(
        Modifier
            .fillMaxWidth()
            .clip(shape)
            .openMenuPlace(isOpenPage, shape)
            .selectable(isOpenPage, role = Role.Tab, onClick = onTap)
            .menuRowName(page, inboxCount)
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.medium),
        Arrangement.spacedBy(GhemotocSpace.medium),
        Alignment.CenterVertically,
    ) {
        MenuIcon(page, isOpenPage)
        val style = GhemotocText.menuRow
        Text(
            menuPageName(page),
            Modifier.weight(1f),
            style = if (isOpenPage) style.copy(fontWeight = FontWeight.SemiBold) else style,
            color = colors.heading,
        )
        if (page == MenuPage.Inbox) InboxBadge(inboxCount)
    }
}

/** The page's icon: filled and raspberry while it is open. The name beside it says which page it is. */
@Composable
internal fun MenuIcon(page: MenuPage, isOpenPage: Boolean) {
    val colors = GhemotocTokens.colors
    Icon(menuPageIcon(page, isOpenPage), contentDescription = null, Modifier.size(GhemotocSize.icon), tint = if (isOpenPage) colors.link else colors.heading)
}

/** What a screen reader says: the name, and for the Inbox how much is new. */
@Composable
internal fun Modifier.menuRowName(page: MenuPage, inboxCount: Int): Modifier {
    if (page != MenuPage.Inbox) return this
    val name = inboxName(inboxCount)
    // The text inside would be read a second time without this.
    return clearAndSetSemantics { contentDescription = name }
}
