/*
 * The menu at the left of a tablet: the app's pages, the way to close it and the story to continue
 * (S1-E16-18g; board A01; Robert chose the version that closes, 23 Dec 2026).
 * Who calls it: PhoneFrame.
 * What it calls next: ContinueBox and InboxBadge in :shared:ui.
 *
 * Open it is 240 wide, with names beside the icons. Closed it is a rail of 80 with the names under
 * them, so nobody has to learn an icon.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.collapse
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.expand
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.android.R
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.canOpenSideMenu
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.continuing.ContinueBox
import tech.ghemotoc.ui.inbox.InboxBadge
import tech.ghemotoc.ui.inbox.inboxName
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

/**
 * The menu.
 *
 * @param menu open or narrow.
 * @param openPage the page marked as open (menuMarkFor).
 * @param memory opens and closes it.
 * @param onPageTapped called with the page the person tapped.
 */
@Composable
internal fun SideMenuBar(
    menu: SideMenu,
    openPage: MenuPage?,
    state: SideMenuState,
    memory: SideMenuMemory,
    onPageTapped: (MenuPage) -> Unit,
) {
    val colors = GhemotocTokens.colors
    val isOpen = menu == SideMenu.Open
    // A visitor has no Inbox, and Together is for members.
    val pages = MenuPage.entries.filter { state.inboxCount != null || !it.isForMembers }
    // The Scaffold has already kept everything clear of the system bars.
    Row(Modifier.fillMaxHeight().background(colors.navGlass)) {
        Column(Modifier.width(if (isOpen) GhemotocSize.menu else GhemotocSize.menuNarrow).fillMaxHeight()) {
            if (canOpenSideMenu(windowSize())) MenuHead(isOpen, memory::turn)
            // Large text can make the pages taller than the window, so they scroll. The narrow menu gives
            // its names nearly the whole width: "Gemeinsam" doesn't fit in less.
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).selectableGroup().padding(if (isOpen) GhemotocSpace.small else GhemotocSpace.tiny, GhemotocSpace.small)) {
                if (isOpen) {
                    pages.forEach { OpenMenuRow(it, it == openPage, state.inboxCount ?: 0) { onPageTapped(it) } }
                } else {
                    NarrowMenuRows(pages, openPage, state.inboxCount ?: 0, onPageTapped)
                }
            }
            val reading = state.toContinue
            if (isOpen && reading != null) {
                ContinueBox(reading, LocalAppNavigator.current, Modifier.padding(GhemotocSpace.small))
            }
        }
        VerticalDivider(color = colors.glassBorder)
    }
}

/** The cat and the name on an open menu, and the button that closes and opens it. */
@Composable
private fun MenuHead(isOpen: Boolean, onTurn: () -> Unit) {
    val turnWords = stringResource(if (isOpen) Res.string.appHome__closeMenu else Res.string.appHome__openMenu)
    Row(
        Modifier.fillMaxWidth().heightIn(min = GhemotocSize.bar).padding(horizontal = GhemotocSpace.small),
        horizontalArrangement = if (isOpen) Arrangement.SpaceBetween else Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (isOpen) ProductName(Modifier.weight(1f).padding(start = GhemotocSpace.small))
        // On the button itself: TalkBack says "expanded" or "collapsed" after its name, from the action it offers.
        val state = Modifier.semantics {
            if (isOpen) collapse { onTurn().let { true } } else expand { onTurn().let { true } }
        }
        IconButton(GhemotocIcons.SideMenu, turnWords, onTurn, state)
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
            .openPlace(isOpenPage, shape)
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
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        if (page == MenuPage.Inbox) InboxBadge(inboxCount)
    }
}

/** The pages in the narrow menu, whose names share one size, as the tabs of a phone do. */
@Composable
private fun NarrowMenuRows(pages: List<MenuPage>, openPage: MenuPage?, inboxCount: Int, onPageTapped: (MenuPage) -> Unit) {
    // The words grow less than other text: the menu stays narrow (Sasha, 23 Dec 2026).
    WithTextLimit(LARGEST_TAB_NAME_SCALE) {
        val nameSize = tabNameSize(pages.map { menuPageName(it) }, GhemotocSize.menuNarrow - GhemotocSpace.tiny * 2)
        pages.forEach { page -> NarrowMenuRow(page, page == openPage, inboxCount, nameSize) { onPageTapped(page) } }
    }
}

/** A page in the narrow menu: its icon on the mark, and its name under it. */
@Composable
private fun NarrowMenuRow(page: MenuPage, isOpenPage: Boolean, inboxCount: Int, nameSize: TextUnit, onTap: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.nav))
            .selectable(isOpenPage, role = Role.Tab, onClick = onTap)
            .menuRowName(page, inboxCount)
            .heightIn(min = GhemotocSize.menuNarrowRow),
        Arrangement.spacedBy(GhemotocSpace.tiny, Alignment.CenterVertically),
        Alignment.CenterHorizontally,
    ) {
        Box(
            Modifier
                .size(GhemotocSize.menuMarkWidth, GhemotocSize.menuMark)
                .openPlace(isOpenPage, CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            MenuIcon(page, isOpenPage)
            if (page == MenuPage.Inbox) InboxBadge(inboxCount, Modifier.align(Alignment.TopEnd))
        }
        Text(
            menuPageName(page),
            fontSize = nameSize,
            style = GhemotocText.tabName,
            color = colors.heading,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

/** The chip of the open page: white with a fine line, so that it shows on the menu (S1-E16-51). */
@Composable
private fun Modifier.openPlace(isOpenPage: Boolean, shape: Shape): Modifier {
    if (!isOpenPage) return this
    val colors = GhemotocTokens.colors
    return background(colors.surfaceBoxInner, shape).border(GhemotocFixed.line, colors.panelBorder, shape)
}

/** The page's icon: filled and raspberry while it is open. The name beside it says which page it is. */
@Composable
private fun MenuIcon(page: MenuPage, isOpenPage: Boolean) {
    val colors = GhemotocTokens.colors
    Icon(menuPageIcon(page, isOpenPage), contentDescription = null, Modifier.size(GhemotocSize.icon), tint = if (isOpenPage) colors.link else colors.heading)
}

/** What a screen reader says: the name, and for the Inbox how much is new. */
@Composable
private fun Modifier.menuRowName(page: MenuPage, inboxCount: Int): Modifier {
    if (page != MenuPage.Inbox) return this
    val name = inboxName(inboxCount)
    // The text inside would be read a second time without this.
    return clearAndSetSemantics { contentDescription = name }
}
