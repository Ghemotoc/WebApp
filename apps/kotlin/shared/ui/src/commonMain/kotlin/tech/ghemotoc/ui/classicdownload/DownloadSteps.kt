/*
 * The steps of the Download window: the choices, the count, what went wrong and the finished file
 * (S1-E16-32; boards B29b, B29d, B29f, B29g, B29h, B29i and B29n).
 * Who calls it: ClassicDownloadWindow.
 * What it calls next: the shared rows and buttons, and FileParts.kt for the finished file.
 */
package tech.ghemotoc.ui.classicdownload

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.bookfile.BookFormat
import tech.ghemotoc.ui.bookfile.FileButtons
import tech.ghemotoc.ui.bookfile.FileIsReady
import tech.ghemotoc.ui.bookfile.FileOutcome
import tech.ghemotoc.ui.bookfile.fileWordsAlign
import tech.ghemotoc.ui.bookfile.pdf.NoPdfReason
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__checkConnection
import tech.ghemotoc.ui.resources.appDownload__noConnection
import tech.ghemotoc.ui.resources.classicDownload__chapter
import tech.ghemotoc.ui.resources.classicDownload__chapter_poem
import tech.ghemotoc.ui.resources.classicDownload__chapters
import tech.ghemotoc.ui.resources.classicDownload__chapters_poem
import tech.ghemotoc.ui.resources.classicDownload__format
import tech.ghemotoc.ui.resources.classicDownload__formats__epub
import tech.ghemotoc.ui.resources.classicDownload__formats__pdf
import tech.ghemotoc.ui.resources.classicDownload__noPdf__length
import tech.ghemotoc.ui.resources.classicDownload__noPdf__length_poem
import tech.ghemotoc.ui.resources.classicDownload__noPdf__letters
import tech.ghemotoc.ui.resources.classicDownload__notMade
import tech.ghemotoc.ui.resources.classicDownload__nothingSaved
import tech.ghemotoc.ui.resources.classicDownload__nothingSavedTryAgain
import tech.ghemotoc.ui.resources.classicDownload__oneChapter
import tech.ghemotoc.ui.resources.classicDownload__oneChapter_poem
import tech.ghemotoc.ui.resources.classicDownload__progress
import tech.ghemotoc.ui.resources.classicDownload__progress_poem
import tech.ghemotoc.ui.resources.classicDownload__stop
import tech.ghemotoc.ui.resources.classicDownload__stoppedAt
import tech.ghemotoc.ui.resources.classicDownload__stoppedAt_poem
import tech.ghemotoc.ui.resources.classicDownload__submit__epub
import tech.ghemotoc.ui.resources.classicDownload__submit__pdf
import tech.ghemotoc.ui.resources.classicDownload__tryAgain
import tech.ghemotoc.ui.resources.classicDownload__unavailable
import tech.ghemotoc.ui.resources.classicDownload__what
import tech.ghemotoc.ui.resources.classicDownload__wholeBook
import tech.ghemotoc.ui.resources.classicDownload__working__epub
import tech.ghemotoc.ui.resources.classicDownload__working__pdf
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.story.isPoetry
import tech.ghemotoc.ui.story.publishedChapters
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the steps show and what a tap on them does.
 *
 * @property formats the formats this phone can make of this book.
 * @property onStart makes the file in this format, which is the picked one from then on.
 * @property arrived how many chapters are there while the file is being made.
 * @property onSaved gets the name of a file the reader saved.
 */
internal class DownloadSteps(
    val story: StoryPageAnswer,
    val picks: DownloadPicks,
    val formats: List<BookFormat>,
    val arrived: Int,
    val onPick: (DownloadPicks) -> Unit,
    val onOpenChapters: () -> Unit,
    val onStart: (BookFormat) -> Unit,
    val onStop: () -> Unit,
    val onSaved: (fileName: String) -> Unit,
) {
    /** How many chapters go in the file. */
    val total: Int get() = if (picks.isWholeBook) story.publishedChapters.size else 1
}

/** What the window holds in [phase]. */
@Composable
internal fun StepContent(phase: DownloadPhase, steps: DownloadSteps, hasNoApp: Boolean) = when (phase) {
    DownloadPhase.Choosing -> Choices(steps)
    DownloadPhase.Making -> Progress(steps)
    is DownloadPhase.Failed -> Fault(phase.fault, steps.story.isPoetry)
    is DownloadPhase.Ready -> FileIsReady(phase.file, hasNoApp)
}

/**
 * The buttons of [phase], or null for a step that only has the window's own Close.
 *
 * @param hasNoApp true after Open found no app; Save is the main button then.
 */
internal fun stepButtons(
    phase: DownloadPhase,
    steps: DownloadSteps,
    hasNoApp: Boolean,
    onNoApp: () -> Unit,
    onNotSaved: (Boolean) -> Unit,
): (@Composable () -> Unit)? = when (phase) {
    DownloadPhase.Choosing -> ({
        MainButton(submitWords(steps.picks.format), { steps.onStart(steps.picks.format) }, icon = GhemotocIcons.Download.takeIf { isApplePhone })
    })
    DownloadPhase.Making -> ({ QuietButton(stringResource(Res.string.classicDownload__stop), steps.onStop) })
    is DownloadPhase.Ready -> ({ FileButtons(phase.file, hasNoApp, onNoApp, onNotSaved, steps.onSaved) })
    is DownloadPhase.Failed -> when (phase.fault) {
        DownloadFault.Unavailable -> null
        // The same PDF would fail again, so the way on is the other format.
        is DownloadFault.NoPdf -> ({ MainButton(submitWords(BookFormat.EPUB), { steps.onStart(BookFormat.EPUB) }) })
        else -> ({ MainButton(stringResource(Res.string.classicDownload__tryAgain), { steps.onStart(steps.picks.format) }) })
    }
}

/** "What" and "Format". */
@Composable
private fun Choices(steps: DownloadSteps) {
    val picks = steps.picks
    val isPoetry = steps.story.isPoetry
    SettingsGroup(stringResource(Res.string.classicDownload__what)) {
        row {
            ChoiceRows(
                listOf(true, false),
                picks.isWholeBook,
                nameOf = { isWholeBook -> if (isWholeBook) stringResource(Res.string.classicDownload__wholeBook) else oneChapterWords(isPoetry) },
                hintOf = { isWholeBook -> if (isWholeBook) countWords(steps.story) else null },
            ) { steps.onPick(picks.copy(isWholeBook = it)) }
        }
        if (!picks.isWholeBook) row { ChapterRow(steps) }
    }
    SettingsGroup(stringResource(Res.string.classicDownload__format)) {
        row {
            if (steps.formats.size == 1) {
                // One format is no choice, so it stands there as a fact.
                SettingRow(formatWords(steps.formats.first()), onOpen = null)
            } else {
                ChoiceRows(steps.formats, picks.format, nameOf = { formatWords(it) }) { steps.onPick(picks.copy(format = it)) }
            }
        }
    }
}

/** The chapter that "One chapter" stands for; it opens the list. */
@Composable
private fun ChapterRow(steps: DownloadSteps) {
    val chapter = steps.story.publishedChapters.first { it.code == steps.picks.chapterCode }
    SettingRow(chapterWord(steps.story.isPoetry), steps.onOpenChapters, line = chapterTitle(chapter, steps.story.isPoetry))
}

/** "Chapter" or "Poem". */
@Composable
internal fun chapterWord(isPoetry: Boolean): String =
    stringResource(if (isPoetry) Res.string.classicDownload__chapter_poem else Res.string.classicDownload__chapter)

@Composable
private fun oneChapterWords(isPoetry: Boolean): String =
    stringResource(if (isPoetry) Res.string.classicDownload__oneChapter_poem else Res.string.classicDownload__oneChapter)

/** "365 chapters". */
@Composable
private fun countWords(story: StoryPageAnswer): String {
    val count = story.publishedChapters.size
    val words = if (story.isPoetry) Res.plurals.classicDownload__chapters_poem else Res.plurals.classicDownload__chapters
    return pluralStringResource(words, count, count)
}

@Composable
private fun formatWords(format: BookFormat): String = when (format) {
    BookFormat.EPUB -> stringResource(Res.string.classicDownload__formats__epub)
    BookFormat.PDF -> stringResource(Res.string.classicDownload__formats__pdf)
}

@Composable
private fun submitWords(format: BookFormat): String = when (format) {
    BookFormat.EPUB -> stringResource(Res.string.classicDownload__submit__epub)
    BookFormat.PDF -> stringResource(Res.string.classicDownload__submit__pdf)
}

@Composable
private fun workingWords(format: BookFormat): String = when (format) {
    BookFormat.EPUB -> stringResource(Res.string.classicDownload__working__epub)
    BookFormat.PDF -> stringResource(Res.string.classicDownload__working__pdf)
}

/** The bar and "112 of 365 chapters". */
@Composable
private fun Progress(steps: DownloadSteps) {
    val isPoetry = steps.story.isPoetry
    val spokenCount = countReadOut(steps.arrived, steps.total)
    val spoken = spokenCount?.let { progressWords(it, steps.total, isPoetry) }.orEmpty()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(
            workingWords(steps.picks.format),
            Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
            textAlign = fileWordsAlign,
        )
        ProgressBar(steps.arrived, steps.total)
        Text(
            progressWords(steps.arrived, steps.total, isPoetry),
            // A new number at every chapter would never let a screen reader finish.
            Modifier.fillMaxWidth().clearAndSetSemantics {
                contentDescription = spoken
                liveRegion = LiveRegionMode.Polite
            },
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
            textAlign = fileWordsAlign,
        )
    }
}

@Composable
private fun progressWords(arrived: Int, total: Int, isPoetry: Boolean): String {
    val words = if (isPoetry) Res.plurals.classicDownload__progress_poem else Res.plurals.classicDownload__progress
    return pluralStringResource(words, total, arrived, total)
}

/** The bar, filled as far as the work has come. */
@Composable
private fun ProgressBar(arrived: Int, total: Int) {
    val colors = GhemotocTokens.colors
    val part = arrived.toFloat() / total
    Box(
        Modifier
            .fillMaxWidth()
            .semantics { progressBarRangeInfo = ProgressBarRangeInfo(part, 0f..1f) }
            .clip(RoundedCornerShape(GhemotocFixed.cornerProgress))
            .height(GhemotocFixed.progressLine)
            .background(colors.border),
    ) {
        Box(Modifier.fillMaxWidth(part).height(GhemotocFixed.progressLine).background(colors.plumFrom))
    }
}

/** What went wrong and what to do about it. */
@Composable
private fun Fault(fault: DownloadFault, isPoetry: Boolean) = when (fault) {
    DownloadFault.Unavailable -> FileOutcome(stringResource(Res.string.classicDownload__unavailable), hint = null)
    DownloadFault.NoConnection ->
        FileOutcome(stringResource(Res.string.appDownload__noConnection), stringResource(Res.string.appDownload__checkConnection))
    is DownloadFault.NoPdf -> FileOutcome(stringResource(noPdfWords(fault.reason, isPoetry)), hint = null)
    is DownloadFault.StoppedAt -> {
        val words = if (isPoetry) Res.string.classicDownload__stoppedAt_poem else Res.string.classicDownload__stoppedAt
        FileOutcome(stringResource(words, fault.chapterNumber), stringResource(Res.string.classicDownload__nothingSaved))
    }
    is DownloadFault.NotMade -> FileOutcome(
        stringResource(Res.string.classicDownload__notMade),
        stringResource(if (fault.isConnection) Res.string.classicDownload__nothingSaved else Res.string.classicDownload__nothingSavedTryAgain),
    )
}

private fun noPdfWords(reason: NoPdfReason, isPoetry: Boolean): StringResource = when (reason) {
    NoPdfReason.LETTERS -> Res.string.classicDownload__noPdf__letters
    NoPdfReason.LENGTH ->
        if (isPoetry) Res.string.classicDownload__noPdf__length_poem else Res.string.classicDownload__noPdf__length
}
