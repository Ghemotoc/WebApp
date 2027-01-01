/*
 * Another name for a series, and deleting it (S1-E16-41; the website's SeriesSettingsDialog).
 * Who calls it: SeriesScreen, from the three dots in its bar.
 * What it calls next: SeriesModel.rename() and delete(); the Atlas' own windows for a name and a question.
 */
package tech.ghemotoc.ui.series

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.MySeries
import tech.ghemotoc.ui.atlas.AtlasSaving
import tech.ghemotoc.ui.atlas.DeleteWindow
import tech.ghemotoc.ui.atlas.DeleteWords
import tech.ghemotoc.ui.atlas.ItemMenu
import tech.ghemotoc.ui.atlas.NameWindow
import tech.ghemotoc.ui.atlas.NameWords
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appAtlas__series__changeFailed
import tech.ghemotoc.ui.resources.atlas__series__atlas__settings
import tech.ghemotoc.ui.resources.atlas__series__dialog__name
import tech.ghemotoc.ui.resources.atlas__series__dialog__nameRequired
import tech.ghemotoc.ui.resources.atlas__series__settingsPanel__delete
import tech.ghemotoc.ui.resources.atlas__series__settingsPanel__deleteConfirm
import tech.ghemotoc.ui.resources.atlas__series__settingsPanel__deleteNo
import tech.ghemotoc.ui.resources.atlas__series__settingsPanel__deleteYes
import tech.ghemotoc.ui.resources.manageChapters__rename
import tech.ghemotoc.ui.resources.manageChapters__save

/** The windows the menu opens. */
internal enum class SeriesWindow { Rename, Delete }

/** The three dots of a series. */
@Composable
internal fun SeriesMenu(onOpen: (SeriesWindow) -> Unit) = ItemMenu(
    stringResource(Res.string.atlas__series__atlas__settings),
    listOf(
        stringResource(Res.string.manageChapters__rename) to { onOpen(SeriesWindow.Rename) },
        stringResource(Res.string.atlas__series__settingsPanel__delete) to { onOpen(SeriesWindow.Delete) },
    ),
)

/** The open window. @param onDeleted leaves the page: the series isn't there any more. */
@Composable
internal fun SeriesWindows(
    window: SeriesWindow,
    series: MySeries,
    state: SeriesState,
    model: SeriesModel,
    onClose: () -> Unit,
    onDeleted: () -> Unit,
) {
    val saving = AtlasSaving(state.isBusy, state.failure)
    val problem = seriesFailure(state.failure, Res.string.appAtlas__series__changeFailed)
    val close = {
        model.failureSeen()
        onClose()
    }
    when (window) {
        SeriesWindow.Rename -> NameWindow(
            NameWords(
                title = stringResource(Res.string.manageChapters__rename),
                label = stringResource(Res.string.atlas__series__dialog__name),
                button = stringResource(Res.string.manageChapters__save),
                missing = stringResource(Res.string.atlas__series__dialog__nameRequired),
            ),
            start = series.name,
            longest = LONGEST_SERIES_NAME,
            saving,
            problem,
            onSave = { model.rename(it, close) },
            onClose = close,
        )
        SeriesWindow.Delete -> DeleteWindow(
            DeleteWords(
                title = stringResource(Res.string.atlas__series__settingsPanel__deleteConfirm, series.name),
                confirm = stringResource(Res.string.atlas__series__settingsPanel__deleteYes),
                keep = stringResource(Res.string.atlas__series__settingsPanel__deleteNo),
            ),
            saving,
            problem,
            onDelete = { model.delete(onDeleted) },
            onKeep = close,
        )
    }
}
