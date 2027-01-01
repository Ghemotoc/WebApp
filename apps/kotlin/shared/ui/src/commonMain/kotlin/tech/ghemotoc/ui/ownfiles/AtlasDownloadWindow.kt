/*
 * "Download the Atlas": this book or the whole series, which parts, pictures and private notes
 * (S1-E16-41; board W01; the website's AtlasDownloadForm.tsx). Every choice starts as on the website.
 * Who calls it: AtlasHomePage.
 * What it calls next: SeriesRepository for the story's series, AtlasDownloadMaker and FileWindow.
 */
package tech.ghemotoc.ui.ownfiles

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import kotlin.time.Clock
import okio.FileSystem
import okio.SYSTEM
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MySeries
import tech.ghemotoc.ui.bookfile.BookShelf
import tech.ghemotoc.ui.components.CheckRow
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.platform.bookFolder
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__download__atlasWord
import tech.ghemotoc.ui.resources.atlas__download__fileLine
import tech.ghemotoc.ui.resources.atlas__download__making
import tech.ghemotoc.ui.resources.atlas__download__partNote__cast
import tech.ghemotoc.ui.resources.atlas__download__partNote__chapterPlans
import tech.ghemotoc.ui.resources.atlas__download__partNote__ideas
import tech.ghemotoc.ui.resources.atlas__download__partNote__marketing
import tech.ghemotoc.ui.resources.atlas__download__partNote__storyline
import tech.ghemotoc.ui.resources.atlas__download__partNote__world
import tech.ghemotoc.ui.resources.atlas__download__part__cast
import tech.ghemotoc.ui.resources.atlas__download__part__chapterPlans
import tech.ghemotoc.ui.resources.atlas__download__part__ideas
import tech.ghemotoc.ui.resources.atlas__download__part__marketing
import tech.ghemotoc.ui.resources.atlas__download__part__storyline
import tech.ghemotoc.ui.resources.atlas__download__part__world
import tech.ghemotoc.ui.resources.atlas__download__parts
import tech.ghemotoc.ui.resources.atlas__download__partsRequired
import tech.ghemotoc.ui.resources.atlas__download__pictures
import tech.ghemotoc.ui.resources.atlas__download__picturesNote
import tech.ghemotoc.ui.resources.atlas__download__private
import tech.ghemotoc.ui.resources.atlas__download__privateNote
import tech.ghemotoc.ui.resources.atlas__download__submit
import tech.ghemotoc.ui.resources.atlas__download__thisBook
import tech.ghemotoc.ui.resources.atlas__download__thisBookNote
import tech.ghemotoc.ui.resources.atlas__download__title
import tech.ghemotoc.ui.resources.atlas__download__what
import tech.ghemotoc.ui.resources.atlas__download__wholeSeries
import tech.ghemotoc.ui.resources.atlas__download__wholeSeriesNote
import tech.ghemotoc.ui.resources.atlas__download__wholeSeriesNoteTwo
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the window needs to know first. @property series the story's series, or null. */
private class AtlasFacts(val series: MySeries?, val writerName: String)

/** The window. @param storyTitle the open book. */
@Composable
internal fun AtlasDownloadWindow(storySlug: String, storyTitle: String, onClose: () -> Unit) {
    val backend = LocalGhemotocBackend.current
    val facts by produceState<AtlasFacts?>(initialValue = null) {
        // Without an answer the window still works for this book; the file itself says more if the phone is offline.
        val series = (backend.series.mine() as? DataResult.Success)?.value.orEmpty()
        val writer = (backend.myProfile.own() as? DataResult.Success)?.value
        value = AtlasFacts(series.firstOrNull { one -> one.books.any { it.slug == storySlug } }, writer?.shownName.orEmpty())
    }
    val known = facts
    if (known != null) {
        AtlasChoiceWindow(storySlug, storyTitle, known, onClose)
        return
    }
    val title = stringResource(Res.string.atlas__download__title)
    WindowPage(title, onClose) {
        LoadingPlaceholder(title) { repeat(AtlasPart.entries.size) { SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.touch)) } }
    }
}

/** The window once the series is known. */
@Composable
private fun AtlasChoiceWindow(storySlug: String, storyTitle: String, facts: AtlasFacts, onClose: () -> Unit) {
    val series = facts.series
    var isWholeSeries by rememberSaveable { mutableStateOf(series != null) }
    var leftOut by rememberSaveable { mutableStateOf(emptyList<String>()) }
    var hasPictures by rememberSaveable { mutableStateOf(true) }
    var hasPrivate by rememberSaveable { mutableStateOf(true) }
    var isMissingPart by remember(leftOut) { mutableStateOf(false) }
    val parts = AtlasPart.entries.filter { it.name !in leftOut }.toSet()
    val today = longDate(Clock.System.now())
    val atlasWord = stringResource(Res.string.atlas__download__atlasWord)
    val maker = rememberAtlasDownloadMaker(atlasWord, today)
    val fileTitle = series?.name?.takeIf { isWholeSeries } ?: storyTitle
    val task = FileTask(
        title = stringResource(Res.string.atlas__download__title),
        submit = stringResource(Res.string.atlas__download__submit),
        working = stringResource(Res.string.atlas__download__making),
        problem = stringResource(Res.string.atlas__download__partsRequired).takeIf { isMissingPart },
        mayStart = {
            isMissingPart = parts.isEmpty()
            parts.isNotEmpty()
        },
        make = { maker.make(storySlug, isWholeSeries, facts.writerName, AtlasChoice(parts, hasPictures, hasPrivate)) },
    )
    FileWindow(task, onClose) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
            if (series != null) BookOrSeries(storyTitle, series, isWholeSeries) { isWholeSeries = it }
            SettingsGroup(stringResource(Res.string.atlas__download__parts)) {
                AtlasPart.entries.forEach { part ->
                    row {
                        CheckRow(stringResource(part.words), stringResource(part.note), part in parts) { isTicked ->
                            leftOut = if (isTicked) leftOut - part.name else leftOut + part.name
                        }
                    }
                }
            }
            SettingsGroup {
                row {
                    SwitchRow(
                        stringResource(Res.string.atlas__download__pictures),
                        stringResource(Res.string.atlas__download__picturesNote),
                        hasPictures,
                        { hasPictures = it },
                    )
                }
                row {
                    SwitchRow(
                        stringResource(Res.string.atlas__download__private),
                        stringResource(Res.string.atlas__download__privateNote),
                        hasPrivate,
                        { hasPrivate = it },
                    )
                }
            }
            HintLine(
                stringResource(Res.string.atlas__download__fileLine, atlasFileName(fileTitle, atlasWord, today), GhemotocBrand.productName),
            )
        }
    }
}

/** "This book" or "Whole series", for a story in a series. */
@Composable
private fun BookOrSeries(storyTitle: String, series: MySeries, isWholeSeries: Boolean, onPick: (isWholeSeries: Boolean) -> Unit) {
    val seriesNote = if (series.books.size == 2) Res.string.atlas__download__wholeSeriesNoteTwo else Res.string.atlas__download__wholeSeriesNote
    SettingsGroup(stringResource(Res.string.atlas__download__what)) {
        row {
            ChoiceRows(
                listOf(false, true),
                isWholeSeries,
                nameOf = { stringResource(if (it) Res.string.atlas__download__wholeSeries else Res.string.atlas__download__thisBook) },
                hintOf = {
                    if (it) stringResource(seriesNote, series.name) else stringResource(Res.string.atlas__download__thisBookNote, storyTitle)
                },
                onPick = onPick,
            )
        }
    }
}

/** The maker for this window. */
@Composable
private fun rememberAtlasDownloadMaker(atlasWord: String, today: String): AtlasDownloadMaker {
    val ownData = LocalGhemotocBackend.current.ownData
    val words = rememberFileWords()
    val folder = bookFolder()
    return remember(ownData, words, atlasWord, today) {
        AtlasDownloadMaker(ownData, words, BookShelf(folder, FileSystem.SYSTEM), atlasWord, today)
    }
}

private val AtlasPart.words: StringResource
    get() = when (this) {
        AtlasPart.CAST -> Res.string.atlas__download__part__cast
        AtlasPart.WORLD -> Res.string.atlas__download__part__world
        AtlasPart.IDEAS -> Res.string.atlas__download__part__ideas
        AtlasPart.STORYLINE -> Res.string.atlas__download__part__storyline
        AtlasPart.CHAPTER_PLANS -> Res.string.atlas__download__part__chapterPlans
        AtlasPart.MARKETING -> Res.string.atlas__download__part__marketing
    }

private val AtlasPart.note: StringResource
    get() = when (this) {
        AtlasPart.CAST -> Res.string.atlas__download__partNote__cast
        AtlasPart.WORLD -> Res.string.atlas__download__partNote__world
        AtlasPart.IDEAS -> Res.string.atlas__download__partNote__ideas
        AtlasPart.STORYLINE -> Res.string.atlas__download__partNote__storyline
        AtlasPart.CHAPTER_PLANS -> Res.string.atlas__download__partNote__chapterPlans
        AtlasPart.MARKETING -> Res.string.atlas__download__partNote__marketing
    }
