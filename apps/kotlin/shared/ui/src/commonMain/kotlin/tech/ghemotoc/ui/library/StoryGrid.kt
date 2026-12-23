/*
 * A shelf's stories as a grid of covers that loads more as it scrolls (APPS-LIB-1; board C02).
 * Who calls it: ShelfScreen.
 * What it calls next: whatever the screen passes for a tap and a long press.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.covers.CoverChoice
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coversForRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__moreFailed
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.stories.SHELF_COVER_WIDTH
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.theme.GhemotocTokens

/** One choice in a cover's menu. */
internal class CoverChoiceInMenu(val text: String, val isWarning: Boolean = false, val onPick: () -> Unit)

/**
 * The grid.
 *
 * @param header stands above the covers and scrolls with them.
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
    LazyVerticalGrid(
        // As many covers of the one size as fit; three on most phones.
        columns = GridCells.Adaptive(SHELF_COVER_WIDTH),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(20.dp),
    ) {
        item(key = "header", span = { GridItemSpan(maxLineSpan) }) { header() }
        itemsIndexed(pile.stories, key = { _, story -> story.id }) { index, story ->
            GridCover(story, covers[index], onOpen = { onOpen(story) }, menuLabel, menuFor(story))
        }
        if (pile.hasMore) {
            item(key = "more", span = { GridItemSpan(maxLineSpan) }) { MoreFoot(pile, onMore) }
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
    Box(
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
            SHELF_COVER_WIDTH,
            spokenName = spokenCover(story),
        )
        DropdownMenu(isMenuOpen, onDismissRequest = { isMenuOpen = false }) {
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
                style = MaterialTheme.typography.bodyMedium,
                color = if (choice.isWarning) colors.destructive else colors.heading,
            )
        },
        onClick = {
            close()
            choice.onPick()
        },
    )
}

/** The foot of a list that goes on: it asks for the next stories as soon as it shows. */
@Composable
internal fun MoreFoot(pile: StoryPile, onMore: () -> Unit) {
    // After a failure the reader asks again; asking by itself would repeat without end.
    if (!pile.hasMoreFailed) LaunchedEffect(pile.stories.size) { onMore() }
    Column(
        Modifier.fillMaxWidth().padding(vertical = 16.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        if (pile.hasMoreFailed) {
            ProblemLine(stringResource(Res.string.appLibrary__moreFailed))
            LinkButton(stringResource(Res.string.appStates__tryAgain), onMore)
        } else {
            CircularProgressIndicator(Modifier.size(24.dp), color = GhemotocTokens.colors.accent)
        }
    }
}
