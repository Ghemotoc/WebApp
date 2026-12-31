/*
 * Two texts of the same chapter, after another device changed it too (S1-E16-13; the website's
 * CompareVersionsDialog.tsx; boards X50b and X50c of 23 Dec 2026). Nothing is overwritten before the writer picks one.
 * Who calls it: ChapterEditorScreen.
 * What it calls next: ChapterSaver, with the text to keep. ChapterSaver puts the other one in
 * the chapter's History first (S1-E3-16).
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.TextUnit
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ChapterSaver
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.data.SaveState
import tech.ghemotoc.data.SavedChapter
import tech.ghemotoc.data.VersionChoice
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.FullWindowPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.rememberCopyText
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__tryAgain
import tech.ghemotoc.ui.resources.appWrite__compare__copy
import tech.ghemotoc.ui.resources.appWrite__compare__failedBody
import tech.ghemotoc.ui.resources.appWrite__compare__failedTitle
import tech.ghemotoc.ui.resources.appWrite__compare__other
import tech.ghemotoc.ui.resources.appWrite__emptyText
import tech.ghemotoc.ui.resources.editor__compare__heading
import tech.ghemotoc.ui.resources.editor__compare__keepThis
import tech.ghemotoc.ui.resources.editor__compare__savedAt
import tech.ghemotoc.ui.resources.editor__compare__thisDevice
import tech.ghemotoc.ui.resources.editor__compare__unsaved
import tech.ghemotoc.ui.resources.editor__conflict__keepFailed
import tech.ghemotoc.ui.resources.editor__history__copied
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAgo
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The two tabs, in order. */
private const val THIS_DEVICE = 0
private const val OTHER_DEVICE = 1

/** One text to show. @property savedAt when it was saved, in words, or null. @property onKeep keeps it. */
private class Version(val savedAt: String?, val words: ChapterWords, val paragraphs: List<AnnotatedString>, val onKeep: () -> Unit)

/**
 * Both texts, one at a time. Closing it, or going back, picks nothing.
 *
 * @param mine this device's text.
 * @param conflict the other device's text, when it could be read, and what became of the last pick.
 */
@Composable
internal fun CompareVersions(mine: ChapterSheet.Open, conflict: SaveState.Conflict, saver: ChapterSaver, onClose: () -> Unit) {
    var picked by rememberSaveable { mutableStateOf(THIS_DEVICE) }
    val reading by LocalGhemotocBackend.current.readingSettings.state.collectAsStateWithLifecycle()
    // As on the editor's page: the font and size the member reads in.
    val style = readingTextStyle(reading.settings, windowSize())
    val (thisDevice, otherDevice) = versionsOf(mine, conflict.other, saver, style.fontSize)
    val shown = if (picked == THIS_DEVICE) thisDevice else otherDevice
    // Both open at the first paragraph that differs, so long chapters need no searching.
    val start = when {
        otherDevice == null || thisDevice.words.title != otherDevice.words.title -> 0
        else -> firstDifference(thisDevice.paragraphs, otherDevice.paragraphs)
    }
    // Each text keeps its own place while the writer goes back and forth.
    val scroll = key(picked) { rememberScrollState() }
    FullWindowPage(
        stringResource(Res.string.editor__compare__heading),
        onClose,
        scroll = scroll,
        head = { CompareHead(picked, shown, hasFailed = conflict.choice == VersionChoice.Failed, onPick = { picked = it }) },
        buttons = shown?.let { { VersionButtons(it) } },
    ) {
        if (shown == null) OtherTextMissing(saver::tryAgain) else key(picked) { VersionText(shown, start, scroll, style) }
    }
}

/** This device's text and the other one, which is null while it could not be read. */
@Composable
private fun versionsOf(sheet: ChapterSheet.Open, other: SavedChapter?, saver: ChapterSaver, size: TextUnit): Pair<Version, Version?> {
    val layout = writingLayoutOf(sheet.place.layout) ?: WritingLayout.Prose
    val ink = editorInk(size)
    val unsaved = stringResource(Res.string.editor__compare__unsaved)
    val myParagraphs = remember(sheet.words, ink, layout) { paragraphsOf(sheet.words.body, layout, ink) }
    val mine = Version(unsaved, sheet.words, myParagraphs, saver::keepThisText)
    if (other == null) return mine to null
    val saved = timeAgo(other.savedAt)?.let { stringResource(Res.string.editor__compare__savedAt, it) }
    val theirParagraphs = remember(other.words, ink, layout) { paragraphsOf(other.words.body, layout, ink) }
    return mine to Version(saved, other.words, theirParagraphs, saver::keepOtherText)
}

/** The tabs, what became of the last pick, and when the text on show was saved. */
@Composable
private fun CompareHead(picked: Int, shown: Version?, hasFailed: Boolean, onPick: (Int) -> Unit) {
    val names = listOf(stringResource(Res.string.editor__compare__thisDevice), stringResource(Res.string.appWrite__compare__other))
    Column(
        Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        TabsRow(names, picked, onPick)
        if (hasFailed) ProblemLine(stringResource(Res.string.editor__conflict__keepFailed))
        if (shown != null) {
            val count = remember(shown.words) { wordCount(shown.words.body) }
            FactsText(metaLine(shown.savedAt, wordsText(count)), style = GhemotocText.meta.centered(), color = GhemotocTokens.colors.meta)
        }
    }
}

/** The other device's text did not load; trying again reads it once more. */
@Composable
private fun OtherTextMissing(onTryAgain: () -> Unit) {
    StartMessage(
        stringResource(Res.string.appWrite__compare__failedTitle),
        stringResource(Res.string.appWrite__compare__failedBody),
        Modifier.padding(vertical = GhemotocSpace.huge),
    ) {
        ButtonGroup { MainButton(stringResource(Res.string.appStates__tryAgain), onTryAgain) }
    }
}

/** The styled paragraphs of a chapter, or of a part of one. @param noteBefore how many footnotes come before it. */
internal fun paragraphsOf(body: String, layout: WritingLayout, ink: EditorInk, noteBefore: Int = 0): List<AnnotatedString> {
    var firstNote = noteBefore + 1
    return chapterSections(body, layout).flatMap { section ->
        val note = firstNote
        firstNote += notesIn(section)
        when (section) {
            is ChapterSection.Written -> splitParagraphs(DrawnText(section.text, layout, ink, note).words)
            is ChapterSection.Picture -> listOf(AnnotatedString(section.alt))
            is ChapterSection.Kept -> listOf(AnnotatedString(plainLinesOf(section.markdown)))
        }
    }.filter { it.isNotBlank() }
}

/** Cuts [text] at its empty lines; each piece keeps its bold and italic. */
private fun splitParagraphs(text: AnnotatedString): List<AnnotatedString> {
    val pieces = mutableListOf<AnnotatedString>()
    var start = 0
    while (start <= text.length) {
        val gap = text.text.indexOf(PARAGRAPH_GAP, start)
        val end = if (gap < 0) text.length else gap
        pieces += text.subSequence(start, end)
        start = end + PARAGRAPH_GAP.length
    }
    return pieces
}

/** The place of the first paragraph that isn't the same in both; the end when one only goes on. */
private fun firstDifference(mine: List<AnnotatedString>, other: List<AnnotatedString>): Int =
    mine.zip(other).indexOfFirst { (one, two) -> one != two }.takeIf { it >= 0 } ?: minOf(mine.size, other.size)

/** The words. @param start the paragraph to open at. @param scroll the window's place in them. */
@Composable
private fun VersionText(version: Version, start: Int, scroll: ScrollState, style: TextStyle) {
    var startAt by rememberSaveable { mutableStateOf(0) }
    var isPlaced by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(startAt) {
        // Only once: after that the place is the reader's own.
        if (startAt > 0 && !isPlaced) {
            scroll.scrollTo(startAt)
            isPlaced = true
        }
    }
    ReadableText(version.words.title, version.paragraphs, style) { index ->
        if (index == start && start > 0) Modifier.onPlaced { startAt = it.positionInParent().y.toInt() } else Modifier
    }
}

/** A title and its paragraphs, to read. @param placeOf what the paragraph with that number needs to know of its place. */
@Composable
internal fun ReadableText(title: String, paragraphs: List<AnnotatedString>, style: TextStyle, placeOf: (Int) -> Modifier = { Modifier }) {
    val colors = GhemotocTokens.colors
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        if (title.isNotBlank()) Text(title, style = GhemotocText.titlePage, color = colors.heading)
        paragraphs.forEachIndexed { index, words -> Text(words, placeOf(index), style = style, color = colors.storyInk) }
        if (paragraphs.isEmpty()) HintLine(stringResource(Res.string.appWrite__emptyText))
    }
}

/** Keep the text on show, or copy it. */
@Composable
private fun VersionButtons(version: Version) {
    MainButton(stringResource(Res.string.editor__compare__keepThis), version.onKeep)
    CopyButton(version.words.title, version.paragraphs)
}

/** Puts the title and the words on the clipboard, and says so. */
@Composable
internal fun CopyButton(title: String, paragraphs: List<AnnotatedString>) {
    val copy = rememberCopyText()
    var isCopied by remember(paragraphs) { mutableStateOf(false) }
    val words = if (isCopied) Res.string.editor__history__copied else Res.string.appWrite__compare__copy
    QuietButton(
        stringResource(words),
        onClick = {
            copy((listOf(title) + paragraphs.map { it.text }).filter { it.isNotBlank() }.joinToString(PARAGRAPH_GAP))
            isCopied = true
        },
        Modifier.semantics { liveRegion = LiveRegionMode.Polite },
    )
}

/** Stored words as they read, without a title. @param noteBefore how many footnotes come before them. @param color for words that stand back, such as the original beside a translation. */
@Composable
internal fun MarkdownText(markdown: String, layout: WritingLayout, noteBefore: Int, style: TextStyle, color: Color) {
    val ink = editorInk(style.fontSize)
    val paragraphs = remember(markdown, layout, ink) { paragraphsOf(markdown, layout, ink, noteBefore) }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        paragraphs.forEach { Text(it, style = style, color = color) }
    }
}
