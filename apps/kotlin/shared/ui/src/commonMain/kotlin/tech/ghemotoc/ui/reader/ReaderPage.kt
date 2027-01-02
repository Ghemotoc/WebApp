/*
 * A chapter on screen: the bars, the text and its end (APPS-HUB-3; boards B02, B03, B15 to B17 and
 * X11).
 * Who calls it: ReaderScreen, once the chapter is there.
 * What it calls next: TextPage for the bars, ReaderText for each part, ReaderActions for the buttons.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListLayoutInfo
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.unit.Dp
import kotlin.math.roundToInt
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import tech.ghemotoc.data.TimeLeftPlace
import tech.ghemotoc.ui.notes.NotedPart
import tech.ghemotoc.ui.passage.ChoosablePart
import tech.ghemotoc.ui.passage.PassageChoice
import tech.ghemotoc.ui.passage.PassagePart
import tech.ghemotoc.ui.passage.PassageTools
import tech.ghemotoc.ui.passage.WordsWindow
import tech.ghemotoc.ui.platform.OnSystemBack
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The items above the first part of the text. */
private const val ITEMS_ABOVE = 1

/** Where the reader is in the list, as a percent of the text. */
internal fun percentRead(list: LazyListState, text: ReaderText): Double = percentRead(list, text.length, ITEMS_ABOVE)

/** The same for any text of [length] with [itemsAbove] items over its first part. */
internal fun percentRead(list: LazyListState, length: ChapterLength, itemsAbove: Int): Double {
    val layout = list.layoutInfo
    val last = layout.visibleItemsInfo.lastOrNull() ?: return 0.0
    val shown = (layout.readingEdge - last.offset).toFloat() / last.size.coerceAtLeast(1)
    return length.percentAt(last.index - itemsAbove, shown)
}

/** The lowest line that can be read: the bottom bar covers the padding under the list, so it is above that. */
private val LazyListLayoutInfo.readingEdge: Int get() = viewportEndOffset - afterContentPadding

/**
 * Puts the words at [percent] back at the foot of the page, where they were when the place was saved. So
 * the reader sees the page they left, and the place doesn't move each time they come back.
 */
private suspend fun LazyListState.goTo(percent: Double, length: ChapterLength) {
    val index = length.partAt(percent) + ITEMS_ABOVE
    // Step 1: bring the part on screen, because only a part on screen has a height. Just its first line, at
    // the foot: nothing further on is drawn, so the end of the chapter doesn't count as seen.
    scrollToItem(index, 1 - layoutInfo.readingEdge)
    // Step 2: move it until the saved line is the last one.
    val part = layoutInfo.visibleItemsInfo.firstOrNull { it.index == index } ?: return
    val above = layoutInfo.readingEdge - length.shareAt(percent) * part.size
    scrollToItem(index, -above.roundToInt())
}

/**
 * The chapter.
 *
 * @param pageColour the page behind the words and the bars.
 * @param timeLeft where the reader wants the minutes left.
 * @param goesToPlace true to open at the saved place, when there is one; false to offer it.
 * @param onMoved told how far the reader is, once they have moved.
 */
@Composable
internal fun ReaderPage(
    content: ReaderContent.Chapter,
    text: ReaderText,
    look: TextLook,
    pageColour: Color,
    actions: ReaderActions,
    timeLeft: TimeLeftPlace,
    goesToPlace: Boolean,
    onMoved: (Double) -> Unit,
) {
    val list = rememberLazyListState()
    val percent by remember(text) { derivedStateOf { percentRead(list, text).roundToInt() } }
    ReportMoves(list, text, onMoved)
    text.cook?.let { Cooking(it, text, look, list) }
    TextPage(
        percent,
        progressWords(content.answer, percent),
        pageColour,
        timeLeft,
        bar = { ReaderBar(content.answer, pageColour, actions, hasOwnHead = text.cook != null) },
    ) { room, onTap -> ChapterList(content, text, look, list, room, actions, goesToPlace, onTap) }
}

/** Runs a recipe's timers, shows Cook view over the page and, once it closes, the step it was on. */
@Composable
private fun Cooking(cook: CookState, text: ReaderText, look: TextLook, list: LazyListState) {
    RunTimers(cook)
    if (cook.isCooking && text.steps.isNotEmpty()) CookView(cook, text.steps, look, text.pictures)
    val step = cook.stepToShow ?: return
    LaunchedEffect(cook, step) {
        val index = text.indexOfStep(step)
        if (index >= 0) list.scrollToItem(index + ITEMS_ABOVE)
        cook.stepShown()
    }
}

/** Tells where the reader is each time they move; opening the chapter is no move. */
@Composable
private fun ReportMoves(list: LazyListState, text: ReaderText, onMoved: (Double) -> Unit) {
    LaunchedEffect(list, text) {
        snapshotFlow { list.firstVisibleItemIndex to list.firstVisibleItemScrollOffset }
            .distinctUntilChanged()
            .drop(1)
            .collect { onMoved(percentRead(list, text)) }
    }
}

/** The credit line, the parts and the end, drawn as they come into view. A tap hides or shows the bars. */
@Composable
private fun ChapterList(
    content: ReaderContent.Chapter,
    text: ReaderText,
    look: TextLook,
    list: LazyListState,
    room: PaddingValues,
    actions: ReaderActions,
    goesToPlace: Boolean,
    onTap: () -> Unit,
) {
    val scope = rememberCoroutineScope()
    val choice = remember(text) { PassageChoice() }
    // A tap beside selected words ends the selection first, as does the phone's Back.
    val tapped = { if (choice.passage == null) onTap() else choice.clear() }
    if (choice.passage != null) OnSystemBack(choice::clear)
    val saved = content.savedPercent
    var isOfferOpen by rememberSaveable { mutableStateOf(saved != null && !goesToPlace) }
    // Once only: after the phone is turned, or back from another page, the reader stays where they are.
    var hasGone by rememberSaveable { mutableStateOf(false) }
    if (goesToPlace && saved != null && !hasGone) {
        LaunchedEffect(list) {
            // The bars get their height a moment after the page opens. Before that the saved line would
            // land behind the foot, two or three lines too low.
            snapshotFlow { list.layoutInfo.beforeContentPadding }.first { it > 0 }
            list.goTo(saved, text.length)
            hasGone = true
        }
    }
    // The tap isn't a button to a screen reader: with one on, the bars stay where they are.
    LazyColumn(
        Modifier.fillMaxSize().pointerInput(choice) { detectTapGestures { tapped() } },
        state = list,
        contentPadding = room,
    ) {
        item(key = "head") {
            TextWidth(look.column) {
                HeadItems(content, isOfferOpen) { percent ->
                    isOfferOpen = false
                    scope.launch { list.goTo(percent, text.length) }
                }
            }
        }
        textItems(text, look) { index -> PartToRead(index, text, look, actions, choice, tapped) }
        item(key = "end") { TextWidth(look.column) { ChapterEnd(content, actions) } }
    }
    PassageTools(choice, actions.passages, room)
    WordsWindow(choice, actions.passages.meaning)
}

/** One item for each part of the text. */
private fun LazyListScope.textItems(text: ReaderText, look: TextLook, part: @Composable (index: Int) -> Unit) {
    items(text.parts.size, key = { "part-$it" }) { index ->
        TextWidth(look.column, text.hasGapUnder(index)) { part(index) }
    }
}

/** A part of the text, with its notes and with words that can be selected, where it can have any. */
@Composable
private fun PartToRead(
    index: Int,
    text: ReaderText,
    look: TextLook,
    actions: ReaderActions,
    choice: PassageChoice,
    onTap: () -> Unit,
) {
    val words = remember(text, index) { text.plainWords(index) }
    val notes = actions.notes?.counts?.at(index)
    val offered = actions.passages.whereNotes(areOn = notes != null)
    if (words == null || !offered.hasAny) return text.Part(index, look)
    NotedPart(notes, look.body.lineHeight, onOpen = { offered.note?.invoke(index, null) }) {
        ChoosablePart(PassagePart(index, words, notes, offered), choice, onTap) { marks -> text.Part(index, look, marks) }
    }
}

/** What stands over the text, if anything: a credit, the context note, the offer to go back to a saved place. */
@Composable
private fun HeadItems(content: ReaderContent.Chapter, isOfferOpen: Boolean, onGo: (Double) -> Unit) {
    val chapter = content.answer
    Column(Modifier.padding(top = GhemotocSpace.small), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        if (chapter.needsCredit) ChapterCredit(chapter)
        if (chapter.story.historicalDocument != null) HistoricalNote(isFirstChapter = chapter.previousCode == null)
        val saved = content.savedPercent
        if (saved != null && isOfferOpen) SavedPlaceOffer(saved, chapter.isAPoem) { onGo(saved) }
    }
}

/** Keeps an item inside the margins, clear of a camera at the side, with a paragraph's space under it when it [hasGap]. */
@Composable
internal fun TextWidth(widest: Dp, hasGap: Boolean = true, content: @Composable () -> Unit) {
    Box(
        Modifier.fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(horizontal = GhemotocSpace.readerMargin)
            .then(if (hasGap) Modifier.padding(bottom = GhemotocSpace.paragraphs) else Modifier),
        contentAlignment = Alignment.TopCenter,
    ) {
        Box(Modifier.widthIn(max = widest).fillMaxWidth()) { content() }
    }
}
