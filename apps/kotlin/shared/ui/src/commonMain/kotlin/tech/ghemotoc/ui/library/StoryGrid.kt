/*
 * A shelf's stories as a grid of covers that loads more as it scrolls (APPS-LIB-1; board C02).
 * Who calls it: ShelfScreen.
 * What it calls next: whatever the screen passes for a tap and a long press.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import tech.ghemotoc.ui.components.beginsHigher
import tech.ghemotoc.ui.components.roomUnderAppleTitle
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.state.MoreFoot
import tech.ghemotoc.ui.stories.CoverColumns
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** One choice in a cover's menu. */
internal class CoverChoiceInMenu(val text: String, val isWarning: Boolean = false, val onPick: () -> Unit)

/**
 * The grid.
 *
 * @param header a line of facts above the covers; it scrolls with them and stands close to the title.
 * @param onOpen a tap on a cover.
 * @param menuLabel what a long press does, for screen readers.
 * @param menuFor the choices for one story; empty for no menu.
 * @param onMore the reader reached the end of what is shown.
 */
@Composable
internal fun StoryGrid(
    pile: StoryPile,
    header: @Composable () -> Unit,
    onOpen: (StoryCardAnswer) -> Unit,
    menuLabel: String,
    menuFor: @Composable (StoryCardAnswer) -> List<CoverChoiceInMenu>,
    onMore: () -> Unit,
) {
    val covers = remember(pile.stories) { coversForRow(pile.stories.map { it.coverSource }) }
    val room = roomUnderAppleTitle()
    LazyVerticalGrid(
        columns = CoverColumns,
        modifier = Modifier.beginsHigher(room),
        contentPadding = PaddingValues(top = room),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.wide),
    ) {
        item(key = "header", span = { GridItemSpan(maxLineSpan) }) { header() }
        itemsIndexed(pile.stories, key = { _, story -> story.id }) { index, story ->
            GridCover(story, covers[index], onOpen = { onOpen(story) }, menuLabel, menuFor(story))
        }
        if (pile.hasMore) {
            item(key = "more", span = { GridItemSpan(maxLineSpan) }) { MoreFoot(pile.stories.size, pile.hasMoreFailed, onMore) }
        }
    }
}

/** One cover: a tap opens the story, a long press its menu. */
@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun GridCover(
    story: StoryCardAnswer,
    cover: CoverChoice,
    onOpen: () -> Unit,
    menuLabel: String,
    choices: List<CoverChoiceInMenu>,
) {
    var isMenuOpen by remember { mutableStateOf(false) }
    val openMenu: (() -> Unit)? = if (choices.isEmpty()) null else ({ isMenuOpen = true })
    BoxWithConstraints(
        Modifier.combinedClickable(
            role = Role.Button,
            onLongClickLabel = menuLabel,
            onLongClick = openMenu,
            onClick = onOpen,
        ),
    ) {
        StoryCover(
            story.title,
            story.writer.shownName,
            cover,
            // The width its column has: a narrow phone's covers are a little smaller.
            maxWidth,
            spokenName = spokenCover(story),
        )
        DropdownMenu(isMenuOpen, onDismissRequest = { isMenuOpen = false }, containerColor = GhemotocTokens.colors.paper) {
            choices.forEach { choice ->
                MenuRow(choice, close = { isMenuOpen = false })
            }
        }
    }
}

/** One line of the menu; it closes the menu before it acts. */
@Composable
private fun MenuRow(choice: CoverChoiceInMenu, close: () -> Unit) {
    val colors = GhemotocTokens.colors
    DropdownMenuItem(
        text = {
            Text(
                choice.text,
                style = GhemotocText.body,
                color = if (choice.isWarning) colors.destructive else colors.heading,
            )
        },
        onClick = {
            close()
            choice.onPick()
        },
    )
}
