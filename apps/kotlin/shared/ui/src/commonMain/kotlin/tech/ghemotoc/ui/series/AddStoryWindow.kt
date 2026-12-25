/*
 * Picks the story that becomes the next book of a series (S1-E16-28; board E41).
 * Who calls it: SeriesScreen.
 * What it calls next: SeriesModel.add().
 */
package tech.ghemotoc.ui.series

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__addAsBook
import tech.ghemotoc.ui.resources.appAtlas__series__changeFailed
import tech.ghemotoc.ui.resources.atlas__series__add__none
import tech.ghemotoc.ui.resources.atlas__series__atlas__addStory

/** The window. @param books the addresses of the books the series has now. */
@Composable
internal fun AddStoryWindow(content: SeriesContent, books: List<String>, state: SeriesState, model: SeriesModel, onClose: () -> Unit) {
    val free = content.freeStories(books)
    var pickedSlug by rememberSaveable { mutableStateOf(free.firstOrNull()?.slug) }
    val close = {
        model.failureSeen()
        onClose()
    }
    val add: @Composable () -> Unit = {
        MainButton(
            stringResource(Res.string.appAtlas__series__addAsBook, books.size + 1),
            onClick = { pickedSlug?.let { model.add(it, close) } },
            isResting = state.isBusy,
        )
    }
    WindowPage(
        stringResource(Res.string.atlas__series__atlas__addStory),
        close,
        buttons = add.takeIf { free.isNotEmpty() },
        problem = seriesFailure(state.failure, Res.string.appAtlas__series__changeFailed),
    ) {
        if (free.isEmpty()) {
            WindowText(stringResource(Res.string.atlas__series__add__none))
        } else {
            ChoiceRows(free, free.firstOrNull { it.slug == pickedSlug }, nameOf = { it.title }, hintOf = { bookFacts(it) }) { pickedSlug = it.slug }
        }
    }
}
