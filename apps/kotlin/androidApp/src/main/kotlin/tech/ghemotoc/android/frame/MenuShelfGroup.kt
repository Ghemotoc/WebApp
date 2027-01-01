/*
 * The member's shelves in a tablet's open menu: the three opened last (S1-E16-57; Robert, 1 Jan 2027).
 * Who calls it: SideMenuBar.
 * What it calls next: MenuShelves in :shared:ui, which knows the rows and remembers the fold.
 */
package tech.ghemotoc.android.frame

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.collapse
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.expand
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.menu.MenuShelf
import tech.ghemotoc.ui.menu.openMenuPlace
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__lists__count
import tech.ghemotoc.ui.resources.library__tabs__shelves
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the menu shows of the shelves.
 *
 * @property rows the shelves, from the top; empty for a visitor and a member without one.
 * @property openId the shelf on screen, or null.
 * @property isFolded the person keeps the group folded.
 * @property turnFold folds or opens it, and remembers that on this device.
 */
class MenuShelfState(val rows: List<MenuShelf>, val openId: String?, val isFolded: Boolean, val turnFold: () -> Unit) {
    /** True while a row of the group carries the mark of the open page, so Library doesn't. */
    val hasOpenRow: Boolean get() = !isFolded && rows.any { it.id == openId }
}

/**
 * The shelves as the menu can show them now. With large text the group starts folded, and it is left
 * out when the whole menu doesn't fit the window (Sasha's ruling 11, 1 Jan 2027).
 *
 * @param scroll the menu's own scrolling, which tells whether everything fits.
 */
@Composable
internal fun rememberFittingShelves(shelves: MenuShelfState, scroll: ScrollState): MenuShelfState {
    if (!hasLargeText()) return shelves
    val window = windowSize()
    val textSize = LocalDensity.current.fontScale
    var isFolded by remember(window, textSize) { mutableStateOf(true) }
    var fits by remember(window, textSize) { mutableStateOf(true) }
    LaunchedEffect(window, textSize) {
        // Before the first measuring the number is the largest there is.
        snapshotFlow { scroll.maxValue }.collect { hidden -> if (isFolded && hidden in 1 until Int.MAX_VALUE) fits = false }
    }
    return MenuShelfState(if (fits) shelves.rows else emptyList(), shelves.openId, isFolded) { isFolded = !isFolded }
}

/** The head and, unless it is folded, a row for each shelf. Nothing without a shelf. */
@Composable
internal fun MenuShelfGroup(shelves: MenuShelfState, onOpen: (String) -> Unit) {
    if (shelves.rows.isEmpty()) return
    Column(Modifier.padding(top = GhemotocSpace.small)) {
        ShelvesHead(shelves.isFolded, shelves.turnFold)
        if (!shelves.isFolded) shelves.rows.forEach { ShelfRow(it, it.id == shelves.openId) { onOpen(it.id) } }
    }
}

/** "Shelves" and its chevron: the whole row only folds and opens the group. */
@Composable
private fun ShelvesHead(isFolded: Boolean, onTurn: () -> Unit) {
    val ink = GhemotocTokens.colors.meta
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.nav))
            .clickable(role = Role.Button, onClick = onTurn)
            .semantics {
                // TalkBack says "expanded" or "collapsed" from the action it offers.
                if (isFolded) expand { onTurn().let { true } } else collapse { onTurn().let { true } }
            }
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.medium),
        Arrangement.spacedBy(GhemotocSpace.small),
        Alignment.CenterVertically,
    ) {
        Text(
            stringResource(Res.string.library__tabs__shelves),
            Modifier.weight(1f),
            style = GhemotocText.meta.copy(fontWeight = FontWeight.SemiBold),
            color = ink,
        )
        AppIcon(if (isFolded) GhemotocIcons.ChevronRight else GhemotocIcons.ChevronDown, spokenName = null, size = GhemotocSize.iconSmall, tint = ink)
    }
}

/** A shelf: its name, and how many stories stand on it. */
@Composable
private fun ShelfRow(shelf: MenuShelf, isOpenShelf: Boolean, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    val shape = RoundedCornerShape(GhemotocRadii.nav)
    // A name that is cut on screen is still read whole.
    val spokenName = "${shelf.name}, ${pluralStringResource(Res.plurals.library__lists__count, shelf.storyCount, shelf.storyCount)}"
    Row(
        Modifier
            .fillMaxWidth()
            .clip(shape)
            .openMenuPlace(isOpenShelf, shape)
            .selectable(isOpenShelf, role = Role.Tab, onClick = onOpen)
            .clearAndSetSemantics { contentDescription = spokenName }
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.medium),
        Arrangement.spacedBy(GhemotocSpace.small),
        Alignment.CenterVertically,
    ) {
        val style = GhemotocText.menuRow
        Text(
            shelf.name,
            Modifier.weight(1f),
            style = if (isOpenShelf) style.copy(fontWeight = FontWeight.SemiBold) else style,
            color = colors.heading,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Text(shelf.storyCount.toString(), style = GhemotocText.meta, color = colors.meta)
    }
}
