/*
 * Cook view: a recipe one step at a time, large enough to read from the stove (S1-E16-26; boards
 * K03 and K03b; the website's CookView.tsx).
 * Who calls it: ReaderPage, while CookState says it is open.
 * What it calls next: CookState for the step and the timers, KeepScreenOn for the screen.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.PagerState
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredBar
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.pictures.PlainPicture
import tech.ghemotoc.ui.platform.KeepScreenOn
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.recipes__cook__exit
import tech.ghemotoc.ui.resources.recipes__cook__next
import tech.ghemotoc.ui.resources.recipes__cook__previous
import tech.ghemotoc.ui.resources.recipes__cook__screenOn
import tech.ghemotoc.ui.resources.recipes__cook__stepOf
import tech.ghemotoc.ui.state.systemReducesMotion
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.WithTextLimit

/**
 * The view, over the whole screen. The phone's own Back closes it too.
 *
 * @param steps the recipe's steps, at least one.
 * @param pictures the chapter's pictures by their id, for the steps' photos.
 */
@Composable
internal fun CookView(
    cook: CookState,
    steps: List<LayoutRow.RecipeStep>,
    look: TextLook,
    pictures: Map<String, PictureStateAnswer>,
) {
    val full = DialogProperties(usePlatformDefaultWidth = false)
    Dialog(onDismissRequest = cook::closeCookView, properties = full) {
        KeepScreenOn()
        // A window is outside the page's theme on some phones, so the limit on large text is set again.
        WithTextLimit { CookPage(cook, steps, look, pictures) }
    }
}

/** The bar, the step and the two ways on. */
@Composable
internal fun CookPage(
    cook: CookState,
    steps: List<LayoutRow.RecipeStep>,
    look: TextLook,
    pictures: Map<String, PictureStateAnswer>,
) {
    // The writer may have taken a step away since the last time.
    val pager = rememberPagerState(cook.step.coerceIn(steps.indices)) { steps.size }
    LaunchedEffect(cook, pager) { snapshotFlow { pager.settledPage }.collect(cook::goToStep) }
    Column(
        Modifier.fillMaxSize().background(GhemotocTokens.colors.paper).windowInsetsPadding(WindowInsets.safeDrawing),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        CookBar(pager.currentPage + 1, steps.size, cook::closeCookView)
        HorizontalPager(pager, Modifier.weight(1f)) { page ->
            StepPage(steps[page], cook, look, pictures[steps[page].photo?.pictureId])
        }
        OtherTimers(cook, steps, shownStep = steps[pager.currentPage].place)
        CookFoot(pager)
    }
}

/** "Step 5 of 6", read out when the step changes, and the cross on the side each phone has it. */
@Composable
private fun CookBar(number: Int, count: Int, onClose: () -> Unit) {
    val closesAtEnd = LocalDrawsBackButton.current
    val close = @Composable { IconButton(GhemotocIcons.Close, stringResource(Res.string.recipes__cook__exit), onClose) }
    CenteredBar(start = { if (!closesAtEnd) close() }, end = { if (closesAtEnd) close() }) {
        Text(
            stringResource(Res.string.recipes__cook__stepOf, number, count),
            Modifier.semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = GhemotocText.titleWindow,
            color = GhemotocTokens.colors.heading,
        )
    }
}

/**
 * One step in the middle of the room, with its photo and its timer; a long one scrolls. Report stays
 * under the photo in the chapter behind the view, as on the website.
 */
@Composable
private fun StepPage(step: LayoutRow.RecipeStep, cook: CookState, look: TextLook, picture: PictureStateAnswer?) {
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val room = maxHeight
        Column(
            Modifier.verticalScroll(rememberScrollState()).fillMaxWidth().heightIn(min = room)
                .padding(horizontal = GhemotocSpace.readerMargin, vertical = GhemotocSpace.large),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section, Alignment.CenterVertically),
        ) {
            Text(
                step.words,
                Modifier.widthIn(max = look.column),
                style = GhemotocText.titleMessage.copy(fontWeight = FontWeight.Normal, localeList = look.body.localeList),
                color = GhemotocTokens.colors.heading,
                textAlign = TextAlign.Center,
            )
            step.photo?.let { PlainPicture(picture, it.description, GhemotocSize.tallestStepPhoto) }
            if (step.minutes != null) StepTimerButton(cook, step.place, step.minutes, TimerPlace.COOKING)
        }
    }
}

/** The timers of the steps that aren't on screen, so nothing burns while the reader looks ahead. */
@Composable
private fun OtherTimers(cook: CookState, steps: List<LayoutRow.RecipeStep>, shownStep: Int) {
    val others = steps.filter { it.place != shownStep && it.place in cook.startedTimers }
    if (others.isEmpty()) return
    Column(
        Modifier.padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.small),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        others.forEach { step -> step.minutes?.let { StepTimerButton(cook, step.place, it, TimerPlace.OTHER_STEP) } }
    }
}

/** Previous and Next step, side by side, and the line about the screen. */
@Composable
private fun CookFoot(pager: PagerState) {
    val scope = rememberCoroutineScope()
    val jumps = systemReducesMotion()
    fun goTo(page: Int) {
        scope.launch { if (jumps) pager.scrollToPage(page) else pager.animateScrollToPage(page) }
    }
    val page = pager.currentPage
    Column(
        Modifier.fillMaxWidth().padding(horizontal = GhemotocSpace.pageMargin).padding(bottom = GhemotocSpace.large),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
    ) {
        ButtonGroup(Modifier.widthIn(max = GhemotocSize.widestForm)) {
            QuietButton(stringResource(Res.string.recipes__cook__previous), { goTo(page - 1) }, isResting = page == 0)
            QuietButton(stringResource(Res.string.recipes__cook__next), { goTo(page + 1) }, isResting = page == pager.pageCount - 1)
        }
        Text(
            stringResource(Res.string.recipes__cook__screenOn),
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
            textAlign = TextAlign.Center,
        )
    }
}
