/*
 * Picks the shelf a story moves to (APPS-LIB-1; board C02b, Move to another shelf).
 * Who calls it: ShelfScreen.
 * What it calls next: ShelfModel.loadOtherShelves() and move().
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__moveToAnother
import tech.ghemotoc.ui.resources.appLibrary__noOtherShelf
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The sheet. @param story the one that moves. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun MoveSheet(story: StoryCardAnswer, model: ShelfModel, onClose: () -> Unit) {
    val shelves by model.otherShelves.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.appLibrary__moveToAnother)
    LaunchedEffect(story.id) { model.loadOtherShelves() }
    ModalBottomSheet(onDismissRequest = onClose, containerColor = GhemotocTokens.colors.surfaceDialog) {
        Column(
            Modifier
                .verticalScroll(rememberScrollState())
                .padding(start = GhemotocSpace.sheetEdge, end = GhemotocSpace.sheetEdge, bottom = GhemotocSpace.sheetFoot),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        ) {
            SectionHeading(title)
            LibraryPage(
                shelves,
                title,
                onTryAgain = model::loadOtherShelves,
                loading = { SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderList)) },
            ) { others ->
                OtherShelves(others) { target ->
                    model.move(story, target)
                    onClose()
                }
            }
        }
    }
}

/** The shelves to pick from, or where to make one. */
@Composable
private fun OtherShelves(shelves: List<ShelfAnswer>, onPick: (ShelfAnswer) -> Unit) {
    if (shelves.isEmpty()) {
        PageText(stringResource(Res.string.appLibrary__noOtherShelf))
        return
    }
    RowsBox {
        shelves.forEachIndexed { index, shelf ->
            if (index > 0) RowLine()
            BoxRow(GhemotocIcons.Books, shelf.name, onClick = { onPick(shelf) }) { MetaText(shelfFacts(shelf)) }
        }
    }
}
