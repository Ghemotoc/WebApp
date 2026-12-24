/*
 * Picks the shelf a story moves to (APPS-LIB-1; board C02b, Move to another shelf).
 * Who calls it: ShelfScreen.
 * What it calls next: ShelfModel.loadOtherShelves() and move().
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__moveToAnother
import tech.ghemotoc.ui.resources.appLibrary__noOtherShelf
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.theme.GhemotocSize

/** The sheet. @param story the one that moves. */
@Composable
internal fun MoveSheet(story: StoryCardAnswer, model: ShelfModel, onClose: () -> Unit) {
    val shelves by model.otherShelves.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.appLibrary__moveToAnother)
    LaunchedEffect(story.id) { model.loadOtherShelves() }
    WindowPage(title, onClose) {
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

/** The shelves to pick from, or where to make one. */
@Composable
private fun OtherShelves(shelves: List<ShelfAnswer>, onPick: (ShelfAnswer) -> Unit) {
    if (shelves.isEmpty()) {
        WindowText(stringResource(Res.string.appLibrary__noOtherShelf))
        return
    }
    Column {
        shelves.forEach { shelf -> TitleRow(shelf.name, shelfFacts(shelf), onOpen = { onPick(shelf) }) }
    }
}
