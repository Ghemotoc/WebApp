/*
 * A chapter on screen: the bars, the text and its end (APPS-HUB-3; boards B02, B03, B15 to B17 and
 * X11).
 * Who calls it: ReaderScreen, once the chapter is there.
 * What it calls next: ReaderText for each part, ReaderActions for the buttons.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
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
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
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
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.traversalIndex
import androidx.compose.ui.unit.Dp
import kotlin.math.roundToInt
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.launch
import tech.ghemotoc.data.TimeLeftPlace
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The items above the first part of the text. */
private const val ITEMS_ABOVE = 1

/** How far from the top of the screen the words of a saved place land. */
private const val PLACE_FROM_TOP = 0.7f

/** Where the reader is in the list, as a percent of the text. */
internal fun percentRead(list: LazyListState, text: ReaderText): Double {
    val layout = list.layoutInfo
    val last = layout.visibleItemsInfo.lastOrNull() ?: return 0.0
    // The bottom bar covers the padding under the list, so the reading edge is above it.
    val edge = layout.viewportEndOffset - layout.afterContentPadding
    val shown = (edge - last.offset).toFloat() / last.size.coerceAtLeast(1)
    return text.length.percentAt(last.index - ITEMS_ABOVE, shown)
}

/**
 * The chapter.
 *
 * @param pageColour the page behind the words and the bars.
 * @param timeLeft where the reader wants the minutes left.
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
    onMoved: (Double) -> Unit,
) {
    val list = rememberLazyListState()
    val percent by remember(text) { derivedStateOf { percentRead(list, text).roundToInt() } }
    var areBarsShown by rememberSaveable { mutableStateOf(true) }
    var barHeight by remember { mutableIntStateOf(0) }
    var footHeight by remember { mutableIntStateOf(0) }
    ReportMoves(list, text, onMoved)
    text.cook?.let { Cooking(it, text, look, list) }
    Box(Modifier.fillMaxSize()) {
        // The bars lie over the text and the text keeps clear of them, so hiding them moves no line.
        val room = with(LocalDensity.current) { PaddingValues(top = barHeight.toDp(), bottom = footHeight.toDp() + GhemotocSpace.small) }
        ChapterList(content, text, look, list, room, actions) { areBarsShown = !areBarsShown }
        AnimatedVisibility(areBarsShown, enter = fadeIn(), exit = fadeOut()) {
            // Drawn over the text, but read out before it.
            val readFirst = Modifier.semantics {
                isTraversalGroup = true
                traversalIndex = -1f
            }
            Box(readFirst.onSizeChanged { barHeight = it.height }) { ReaderBar(content.answer, pageColour, actions, hasOwnHead = text.cook != null) }
        }
        ReaderFoot(
            content.answer,
            percent,
            pageColour,
            // "At the foot of the page" keeps the minutes in sight; "In the chapter bar" hides them with it.
            isWhole = areBarsShown || timeLeft == TimeLeftPlace.Page,
            Modifier.align(Alignment.BottomCenter).onSizeChanged { footHeight = maxOf(footHeight, it.height) },
        )
    }
}

/** Runs a recipe's timers, shows Cook view over the page and, once it closes, the step it was on. */
@Composable
private fun Cooking(cook: CookState, text: ReaderText, look: TextLook, list: LazyListState) {
    RunTimers(cook)
    if (cook.isCooking && text.steps.isNotEmpty()) CookView(cook, text.steps, look)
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
    onTap: () -> Unit,
) {
    val scope = rememberCoroutineScope()
    var isOfferOpen by rememberSaveable { mutableStateOf(content.savedPercent != null) }
    // The tap isn't a button to a screen reader: with one on, the bars stay where they are.
    LazyColumn(
        Modifier.fillMaxSize().pointerInput(Unit) { detectTapGestures { onTap() } },
        state = list,
        contentPadding = room,
    ) {
        item(key = "head") {
            TextWidth(look.column) {
                HeadItems(content, isOfferOpen) { percent ->
                    isOfferOpen = false
                    val above = (list.layoutInfo.viewportSize.height * PLACE_FROM_TOP).roundToInt()
                    scope.launch { list.scrollToItem(text.length.partAt(percent) + ITEMS_ABOVE, -above) }
                }
            }
        }
        textItems(text, look)
        item(key = "end") { TextWidth(look.column) { ChapterEnd(content, actions) } }
    }
}

/** One item for each part of the text. */
private fun LazyListScope.textItems(text: ReaderText, look: TextLook) {
    items(text.parts.size, key = { "part-$it" }) { index ->
        TextWidth(look.column, text.hasGapUnder(index)) { text.Part(index, look) }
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
private fun TextWidth(widest: Dp, hasGap: Boolean = true, content: @Composable () -> Unit) {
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
