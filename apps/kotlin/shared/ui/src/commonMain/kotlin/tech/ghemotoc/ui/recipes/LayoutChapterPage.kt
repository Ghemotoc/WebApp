/*
 * The editor for a chapter that is a recipe or a how-to (S1-E16-44; boards D26 to D27b of
 * 28 Dec 2026).
 * Who calls it: ChapterEditorScreen, when the chapter has one of the two layouts.
 * What it calls next: OpenSheet for the bar, the foot and the Publish window, which every chapter
 * shares; LayoutForm for the page; the windows of its rows, photos and allergens.
 */
package tech.ghemotoc.ui.recipes

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__saveWord__saved
import tech.ghemotoc.ui.write.ChapterEditorViewModel
import tech.ghemotoc.ui.write.EditorMenu
import tech.ghemotoc.ui.write.EditorPageParts
import tech.ghemotoc.ui.write.OpenSheet
import tech.ghemotoc.ui.write.WebsiteLayoutPage
import tech.ghemotoc.ui.write.chapterMenu
import tech.ghemotoc.ui.write.saveWord

/** The page of [sheet]. @param onChanged the chapter was published, scheduled or taken back. */
@Composable
internal fun LayoutChapterPage(sheet: ChapterSheet.Open, model: ChapterEditorViewModel, onChanged: () -> Unit) {
    val words = layoutTextWords(sheet.place.layout)
    // Fields this version can't read are never written over.
    val page = model.layoutPageFor(sheet, words) ?: return WebsiteLayoutPage(sheet.place)
    SideEffect { page.textWords = words }
    LaunchedEffect(page) { page.saveStart() }
    val photos = rememberPhotoTools(page, model.tools)
    val parts = EditorPageParts(
        active = null,
        canPublish = page::isReady,
        menu = { EditorMenu(chapterMenu(sheet.place, page = null, model.tools)) },
        // Before the first change, the page is as the account has it.
        savedLine = { stringResource(saveWord(sheet.save) ?: Res.string.editor__saveWord__saved) },
        hasLineOverFoot = true,
        countWords = page::countWords,
    ) { room, note -> LayoutForm(page, photos, room, note) }
    PageWithRowPanel(page, photos) { OpenSheet(sheet, model, onChanged, parts) }
    PhotoWindows(sheet.place, photos)
    ContainsWindow(page)
}
