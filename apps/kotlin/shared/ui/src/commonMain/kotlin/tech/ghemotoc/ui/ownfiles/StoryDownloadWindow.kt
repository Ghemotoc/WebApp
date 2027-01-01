/*
 * "Download" in Story settings: the whole story, its published chapters or one chapter, as Word, PDF
 * or Markdown (S1-E16-41; board D19; the website's StoryDownloadDialog.tsx).
 * Who calls it: SettingWindows.kt.
 * What it calls next: OwnDataRepository for the text, StoryDownloadMaker and FileWindow.
 */
package tech.ghemotoc.ui.ownfiles

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import okio.FileSystem
import okio.SYSTEM
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.OwnChapterRow
import tech.ghemotoc.data.OwnData
import tech.ghemotoc.data.OwnRecords
import tech.ghemotoc.data.OwnStoryRow
import tech.ghemotoc.ui.bookfile.BookShelf
import tech.ghemotoc.ui.bookfile.FileOutcome
import tech.ghemotoc.ui.components.ChoiceRow
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.FullWindowPage
import tech.ghemotoc.ui.components.RowInGroup
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.platform.bookFolder
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__formats__markdown
import tech.ghemotoc.ui.resources.appDownload__formats__pdf
import tech.ghemotoc.ui.resources.appDownload__formats__word
import tech.ghemotoc.ui.resources.dataExport__storyDownload__buttons__word
import tech.ghemotoc.ui.resources.dataExport__storyDownload__chapter
import tech.ghemotoc.ui.resources.dataExport__storyDownload__loadFailed
import tech.ghemotoc.ui.resources.dataExport__storyDownload__making
import tech.ghemotoc.ui.resources.dataExport__storyDownload__nothing
import tech.ghemotoc.ui.resources.dataExport__storyDownload__whats__chapter
import tech.ghemotoc.ui.resources.dataExport__storyDownload__whats__published
import tech.ghemotoc.ui.resources.dataExport__storyDownload__whats__whole
import tech.ghemotoc.ui.resources.dataExport__word__chapterNumber
import tech.ghemotoc.ui.resources.manageChapters__download
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The window. It reads the story when it opens, so the file holds what was saved last. */
@Composable
internal fun StoryDownloadWindow(storySlug: String, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val answer by produceState<DataResult<OwnData>?>(initialValue = null) { value = backend.ownData.everything() }
    val records = (answer as? DataResult.Success)?.value?.records
    val story = records?.liveStories?.firstOrNull { it.slug == storySlug }
    if (records != null && story != null) {
        ReadStoryWindow(story, records, onClose)
        return
    }
    val title = stringResource(Res.string.manageChapters__download)
    WindowPage(title, onClose) {
        if (answer == null) {
            LoadingPlaceholder(title) { repeat(StoryPart.entries.size) { SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.touch)) } }
        } else {
            FileOutcome(stringResource(Res.string.dataExport__storyDownload__loadFailed), hint = null)
        }
    }
}

/** The window once the story is there. */
@Composable
private fun ReadStoryWindow(story: OwnStoryRow, records: OwnRecords, onClose: () -> Unit) {
    val chapters = remember(records) { records.chaptersOf(story) }
    var part by rememberSaveable { mutableStateOf(StoryPart.WHOLE) }
    var chapter by rememberSaveable { mutableStateOf(chapters.firstOrNull()?.position ?: 1) }
    var format by rememberSaveable { mutableStateOf(OwnFormat.WORD) }
    var isPickingChapter by rememberSaveable { mutableStateOf(false) }
    var isNothing by remember(part, chapter) { mutableStateOf(false) }
    val choice = StoryChoice(part, chapter, format)
    val maker = rememberStoryDownloadMaker()
    val task = FileTask(
        title = stringResource(Res.string.manageChapters__download),
        submit = stringResource(Res.string.manageChapters__download),
        working = stringResource(Res.string.dataExport__storyDownload__making),
        problem = stringResource(Res.string.dataExport__storyDownload__nothing).takeIf { isNothing },
        mayStart = {
            isNothing = chaptersFor(choice, chapters).isEmpty()
            !isNothing
        },
        otherFormat = OtherFormat(stringResource(Res.string.dataExport__storyDownload__buttons__word)) { format = OwnFormat.WORD },
        make = { maker.make(story, records, StoryChoice(part, chapter, format)) },
    )
    if (isPickingChapter) {
        ChapterList(chapters, chapter, onClose = { isPickingChapter = false }) {
            chapter = it
            isPickingChapter = false
        }
        return
    }
    FileWindow(task, onClose) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
            SettingsGroup {
                row { ChoiceRows(StoryPart.entries, part, nameOf = { partWords(it) }) { part = it } }
                val picked = chapters.firstOrNull { it.position == chapter }
                if (part == StoryPart.CHAPTER && picked != null) {
                    row {
                        SettingRow(
                            stringResource(Res.string.dataExport__storyDownload__chapter),
                            { isPickingChapter = true },
                            line = chapterWords(picked),
                        )
                    }
                }
            }
            TabsRow(OwnFormat.entries.map { formatWords(it) }, format.ordinal, { format = OwnFormat.entries[it] })
        }
    }
}

/** The maker for this window. */
@Composable
private fun rememberStoryDownloadMaker(): StoryDownloadMaker {
    val ownData = LocalGhemotocBackend.current.ownData
    val words = rememberFileWords()
    val folder = bookFolder()
    return remember(ownData, words) { StoryDownloadMaker(OwnFileWriter(ownData), words, BookShelf(folder, FileSystem.SYSTEM)) }
}

@Composable
private fun partWords(part: StoryPart): String = stringResource(
    when (part) {
        StoryPart.WHOLE -> Res.string.dataExport__storyDownload__whats__whole
        StoryPart.PUBLISHED -> Res.string.dataExport__storyDownload__whats__published
        StoryPart.CHAPTER -> Res.string.dataExport__storyDownload__whats__chapter
    },
)

@Composable
private fun formatWords(format: OwnFormat): String = stringResource(
    when (format) {
        OwnFormat.WORD -> Res.string.appDownload__formats__word
        OwnFormat.PDF -> Res.string.appDownload__formats__pdf
        OwnFormat.MARKDOWN -> Res.string.appDownload__formats__markdown
    },
)

/** "Chapter 3: The storm", as the file names it. */
@Composable
private fun chapterWords(chapter: OwnChapterRow): String {
    val number = stringResource(Res.string.dataExport__word__chapterNumber, chapter.position)
    return if (chapter.shownTitle.isEmpty()) number else "$number: ${chapter.shownTitle}"
}

/** Every chapter, opened at the picked one; a tap picks another. */
@Composable
private fun ChapterList(chapters: List<OwnChapterRow>, picked: Int, onClose: () -> Unit, onPick: (position: Int) -> Unit) {
    // One row before the picked one, so the member sees that there is more above it.
    val list = rememberLazyListState((chapters.indexOfFirst { it.position == picked } - 1).coerceAtLeast(0))
    FullWindowPage(
        stringResource(Res.string.dataExport__storyDownload__chapter),
        onClose = onClose,
        onBack = onClose,
        // Hundreds of rows are drawn as they come into sight.
        scroll = null,
    ) {
        LazyColumn(Modifier.selectableGroup(), state = list) {
            itemsIndexed(chapters, key = { _, chapter -> chapter.id }) { place, chapter ->
                RowInGroup(isLast = place == chapters.lastIndex) {
                    ChoiceRow(chapterWords(chapter), isPicked = chapter.position == picked) { onPick(chapter.position) }
                }
            }
        }
    }
}
