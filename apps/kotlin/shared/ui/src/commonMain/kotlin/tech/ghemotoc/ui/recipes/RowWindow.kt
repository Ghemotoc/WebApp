/*
 * Where the open row is written: a window over the page, or a panel beside it on a wide window
 * (S1-E16-44; boards D26b and D26c of 28 Dec 2026).
 * Who calls it: LayoutChapterPage.
 * What it calls next: RowFields; LayoutPage for Done and Add another.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.key
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SidePanel
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.hasRoomForColumn
import tech.ghemotoc.ui.platform.OnSystemBack
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__fields__addAnother
import tech.ghemotoc.ui.resources.editor__footnote__done
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** True while the open row stands in a panel beside the page, where its row is marked. */
internal val LocalHasRowPanel = compositionLocalOf { false }

/**
 * Told whether a panel stands beside the editor, so that the list of stories makes room for it:
 * the menu, the stories and a panel would leave too little for the page.
 */
internal val LocalStoriesMakeRoom = staticCompositionLocalOf<(Boolean) -> Unit> { {} }

/** The page, with the open row beside it where there is room. */
@Composable
internal fun PageWithRowPanel(page: LayoutPage, photos: PhotoTools, content: @Composable () -> Unit) {
    val hasRoom = hasRoomForColumn()
    val row = page.open.takeIf { hasRoom }
    val makeRoom = LocalStoriesMakeRoom.current
    val isOpen = row != null
    DisposableEffect(isOpen, makeRoom) {
        makeRoom(isOpen)
        onDispose { makeRoom(false) }
    }
    // The editor's own strip already keeps clear of the status bar.
    Row(Modifier.fillMaxSize().consumeWindowInsets(WindowInsets.safeDrawing.only(WindowInsetsSides.Top))) {
        val edge = if (isOpen) Modifier.consumeWindowInsets(WindowInsets.safeDrawing.only(WindowInsetsSides.End)) else Modifier
        Box(Modifier.weight(1f).then(edge)) {
            CompositionLocalProvider(LocalHasRowPanel provides hasRoom, content = content)
        }
        if (row != null) {
            VerticalDivider(color = GhemotocTokens.colors.border)
            RowPanel(page, row, photos)
        }
    }
    if (!hasRoom) RowWindow(page, photos)
}

/** Its buttons are quiet: Publish stays the one main button of the view. */
@Composable
private fun RowPanel(page: LayoutPage, row: OpenRow, photos: PhotoTools) {
    OnSystemBack(page::leaveRow)
    val foot = @Composable {
        ButtonGroup {
            QuietButton(stringResource(Res.string.editor__footnote__done), page::finishRow)
            QuietButton(stringResource(Res.string.appWrite__fields__addAnother), page::addAnother)
        }
    }
    SidePanel(rowTitle(row, page.isRecipe), page::leaveRow, foot) {
        val scroll = key(row) { rememberScrollState() }
        Column(Modifier.fillMaxSize().verticalScroll(scroll).padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.small)) {
            RowFields(row, page.isRecipe, photos)
        }
    }
}

@Composable
private fun RowWindow(page: LayoutPage, photos: PhotoTools) {
    val row = page.open ?: return
    // One window at a time: the photo's takes this one's place, and what is typed stays in the row.
    if (photos.photos.window != null) return
    WindowPage(
        rowTitle(row, page.isRecipe),
        page::leaveRow,
        closesOnTapOutside = false,
        contentKey = row,
        buttons = {
            MainButton(stringResource(Res.string.editor__footnote__done), page::finishRow)
            QuietButton(stringResource(Res.string.appWrite__fields__addAnother), page::addAnother)
        },
    ) { RowFields(row, page.isRecipe, photos) }
}
