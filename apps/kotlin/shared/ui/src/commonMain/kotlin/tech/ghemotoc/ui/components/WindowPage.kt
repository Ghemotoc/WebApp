/*
 * A window that comes up from the foot of the screen, as tall as what it holds, or stands in the middle
 * of a tablet's page (S1-E16-17c; S1-E16-18g; WindowPage on the design boards).
 * It carries a short task or a question: a new shelf, a report, the text settings, "Delete this shelf?".
 * Who calls it: every sheet and every question of the apps.
 * What it calls next: Material's bottom sheet, on both phones. Swiping it down, a tap outside, the
 * system's Back and VoiceOver's escape close it, and so does its own button.
 * Its title, words and buttons share the left edge, and the cross stands at the right (S1-E16-81).
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.BottomSheetDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.ModalBottomSheetProperties
import androidx.compose.material3.SheetValue
import androidx.compose.material3.Text
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.dropShadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.shadow.Shadow
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.resources.appStory__back
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The window over the page that opened it.
 *
 * @param title its name or its question, at the left of its bar.
 * @param onClose it was closed; the screen stops drawing it.
 * @param onBack one step back inside the window, or null when it has one step.
 * @param buttons its buttons, the main one first; null when picking something closes it.
 * @param foot something else than buttons that stays in sight at the foot, such as a field; null for none.
 * @param problem what keeps the buttons from working, right above them, so it is in sight however
 *   far a long window is scrolled; null while there is nothing to fix.
 * @param mustAnswer true for a question in front of a page that is closed: there is no cross and a
 *   tap outside does nothing. Swiping it down and Back still call [onClose], which leaves the page.
 * @param darkensPage false when the reader looks at the page while choosing, as in the text window.
 * @param closesOnTapOutside false while a tap beside the window would lose work.
 * @param contentKey the step on screen, so that the next one starts at its top.
 * @param content what it holds; it scrolls when it is taller than the screen.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun WindowPage(
    title: String,
    onClose: () -> Unit,
    onBack: (() -> Unit)? = null,
    buttons: (@Composable () -> Unit)? = null,
    foot: (@Composable () -> Unit)? = null,
    problem: String? = null,
    mustAnswer: Boolean = false,
    darkensPage: Boolean = true,
    closesOnTapOutside: Boolean = true,
    contentKey: Any? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    // Beside a fold each side is as narrow as a phone, but a sheet would lie across both.
    val isPhone = !hasSideMenu(windowSize()) && LocalWindowsStart.current == null
    ModalBottomSheet(
        onDismissRequest = onClose,
        // Open or closed, never half: the button must stay above the keyboard.
        sheetState = rememberBottomSheetState(SheetValue.Hidden, setOf(SheetValue.Hidden, SheetValue.Expanded)),
        // On a tablet the sheet is the whole screen, and the window stands in its middle.
        sheetMaxWidth = if (isPhone) BottomSheetDefaults.SheetMaxWidth else Dp.Unspecified,
        sheetGesturesEnabled = isPhone,
        // WindowBox draws the window: Material's own sheet can't cast a shadow.
        shape = RectangleShape,
        containerColor = Color.Transparent,
        dragHandle = null,
        contentWindowInsets = { WindowInsets(0) },
        // The page behind a question is closed already, so it isn't darkened as well.
        scrimColor = when {
            mustAnswer -> Color.Transparent
            darkensPage -> BottomSheetDefaults.ScrimColor
            else -> BottomSheetDefaults.ScrimColor.copy(alpha = FAINT_SCRIM)
        },
        properties = ModalBottomSheetProperties(shouldDismissOnClickOutside = !mustAnswer && closesOnTapOutside),
    ) {
        val lastPart: (@Composable () -> Unit)? = when {
            buttons != null -> ({ WindowFoot(buttons, problem) })
            foot != null -> ({ Box(Modifier.padding(top = GhemotocSpace.medium)) { foot() } })
            else -> null
        }
        val close = onClose.takeUnless { mustAnswer }
        InSmallWindow {
            if (isPhone) {
                WindowBox(hasShadow = mustAnswer) { WindowContent(title, close, onBack, lastPart, contentKey, content) }
            } else {
                MiddleWindow(hasShadow = mustAnswer, onTapOutside = close.takeIf { closesOnTapOutside }) {
                    MiddleContent(title, close, onBack, lastPart, contentKey, content)
                }
            }
        }
    }
}

/** A window whose buttons are as wide as its words and stand under each other, like its fields. */
@Composable
private fun InSmallWindow(window: @Composable () -> Unit) = InWindow {
    CompositionLocalProvider(LocalButtonPlace provides ButtonPlace.InColumn, content = window)
}

/**
 * The white window itself, down to the screen's edge.
 *
 * @param hasShadow true where the page behind isn't darkened: the shadow shows where the window starts.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun WindowBox(hasShadow: Boolean, content: @Composable ColumnScope.() -> Unit) {
    // Only Android's screens draw their own Back button, so that tells the two phones apart.
    val isAndroid = LocalDrawsBackButton.current
    val shape = if (isAndroid) BottomSheetDefaults.ExpandedShape else IphoneShape
    val shadow = Shadow(radius = GhemotocSpace.wide, color = BottomSheetDefaults.ScrimColor)
    Column(
        Modifier
            // Room above the window for its shadow.
            .then(if (hasShadow) Modifier.padding(top = GhemotocSpace.wide).dropShadow(shape, shadow) else Modifier)
            .clip(shape)
            .background(GhemotocTokens.colors.surfaceDialog)
            .windowInsetsPadding(BottomSheetDefaults.modalWindowInsets),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        // Apple's windows have no handle.
        if (isAndroid) Handle()
        content()
    }
}

/** Enough to see where a white window starts on a white page, and no more. */
private const val FAINT_SCRIM = 0.1f

/** The corners at the top of a window on iPhone. */
private val IphoneShape = RoundedCornerShape(topStart = GhemotocRadii.dialog, topEnd = GhemotocRadii.dialog)

/** Android's handle. Material's own stands in more room, which pushes the name down. */
@Composable
private fun Handle() {
    Box(
        Modifier
            .padding(top = GhemotocSpace.medium)
            .size(GhemotocSize.windowHandle, GhemotocSpace.tiny)
            .background(GhemotocTokens.colors.controlBorder, CircleShape),
    )
}

/**
 * A tablet's window: in the middle of the page, clear of the keyboard, with room above and under it.
 *
 * @param onTapOutside null where a tap outside does nothing.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun MiddleWindow(hasShadow: Boolean, onTapOutside: (() -> Unit)?, content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(GhemotocRadii.dialog)
    val shadow = Shadow(radius = GhemotocSpace.wide, color = BottomSheetDefaults.ScrimColor)
    // The tap listener outlives a new step of the window, so it always does what the newest one says.
    val currentTap by rememberUpdatedState(onTapOutside)
    Box(
        Modifier
            .fillMaxSize()
            // Not a button to a screen reader: the window's own cross is.
            .pointerInput(Unit) { detectTapGestures { currentTap?.invoke() } }
            .padding(start = LocalWindowsStart.current ?: LocalSideMenu.current.width)
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(GhemotocSpace.section),
        contentAlignment = Alignment.Center,
    ) {
        Column(
            Modifier
                .width(GhemotocSize.widestForm)
                .then(if (hasShadow) Modifier.dropShadow(shape, shadow) else Modifier)
                .clip(shape)
                .background(GhemotocTokens.colors.surfaceDialog)
                // A tap in the window stays in the window.
                .pointerInput(Unit) { detectTapGestures { } },
            content = content,
        )
    }
}

/** The same in a tablet's window, where the buttons stay in sight while a long content scrolls. */
@Composable
private fun ColumnScope.MiddleContent(
    title: String,
    onClose: (() -> Unit)?,
    onBack: (() -> Unit)?,
    foot: (@Composable () -> Unit)?,
    contentKey: Any?,
    content: @Composable ColumnScope.() -> Unit,
) {
    val scroll = key(contentKey) { rememberScrollState() }
    WindowBar(title, onClose, onBack)
    Column(
        Modifier.weight(1f, fill = false).verticalScroll(scroll).padding(horizontal = GhemotocSpace.sheetEdge),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        content = content,
    )
    if (foot != null) StayingFoot(scroll, foot)
    Spacer(Modifier.height(GhemotocSpace.sheetFoot))
}

/** The foot, which stays in sight while the window scrolls. A line above it says that there is more under it. */
@Composable
private fun StayingFoot(scroll: ScrollState, foot: @Composable () -> Unit) {
    if (scroll.canScrollForward) HorizontalDivider(color = GhemotocTokens.colors.border)
    Box(Modifier.padding(horizontal = GhemotocSpace.sheetEdge)) { foot() }
}

/** What stands in a phone's window: its bar, what it holds and its foot. */
@Composable
private fun WindowContent(
    title: String,
    onClose: (() -> Unit)?,
    onBack: (() -> Unit)?,
    foot: (@Composable () -> Unit)?,
    contentKey: Any?,
    content: @Composable ColumnScope.() -> Unit,
) {
    val scroll = key(contentKey) { rememberScrollState() }
    Column(Modifier.fillMaxWidth().imePadding().padding(bottom = GhemotocSpace.sheetFoot)) {
        WindowBar(title, onClose, onBack)
        Column(
            Modifier.weight(1f, fill = false).verticalScroll(scroll).padding(horizontal = GhemotocSpace.sheetEdge),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
            content = content,
        )
        if (foot != null) StayingFoot(scroll, foot)
    }
}

/** What went wrong, then the buttons. */
@Composable
private fun WindowFoot(buttons: @Composable () -> Unit, problem: String?) {
    Column(Modifier.padding(top = GhemotocSpace.wide), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        if (problem != null) ProblemLine(problem)
        ButtonGroup(buttons = buttons)
    }
}

/**
 * The name, where the words under it start, and the cross at the right on both phones. In a later step Back
 * stands before the name.
 */
@Composable
private fun WindowBar(title: String, onClose: (() -> Unit)?, onBack: (() -> Unit)?) {
    // A button brings its own room around its icon.
    val start = if (onBack == null) GhemotocSpace.sheetEdge else GhemotocSpace.tiny
    val end = if (onClose == null) GhemotocSpace.sheetEdge else GhemotocSpace.tiny
    // The first line of the title stands in the middle of the bar, and the buttons stand beside that line.
    val firstLine = with(LocalDensity.current) { GhemotocText.titleWindow.lineHeight.toDp() }
    val overTitle = ((GhemotocSize.bar - firstLine) / 2).coerceAtLeast(GhemotocSpace.small)
    val besideFirstLine = Modifier.padding(top = (overTitle + (firstLine - GhemotocSize.touch) / 2).coerceAtLeast(GhemotocSpace.none))
    Row(
        Modifier.fillMaxWidth().padding(start = start, end = end).heightIn(min = GhemotocSize.bar),
        verticalAlignment = Alignment.Top,
    ) {
        if (onBack != null) IconButton(GhemotocIcons.ArrowLeft, stringResource(Res.string.appStory__back), onBack, besideFirstLine)
        // A question may be long, so it wraps instead of ending in "…". A new step is read out.
        Text(
            title,
            Modifier.weight(1f).padding(top = overTitle, bottom = GhemotocSpace.small).semantics {
                heading()
                liveRegion = LiveRegionMode.Polite
            },
            style = GhemotocText.titleWindow,
            color = GhemotocTokens.colors.heading,
        )
        if (onClose != null) CloseButton(onClose, besideFirstLine)
    }
}

/** The cross. */
@Composable
private fun CloseButton(onClose: () -> Unit, modifier: Modifier = Modifier) =
    IconButton(GhemotocIcons.Close, stringResource(Res.string.appLibrary__close), onClose, modifier)

/** The words of a question or an answer. */
@Composable
fun WindowText(text: String, modifier: Modifier = Modifier) {
    FactsText(
        text,
        modifier.fillMaxWidth(),
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
    )
}
