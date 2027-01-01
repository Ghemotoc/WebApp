/*
 * A list that stands beside the page on a wide window, with one button that closes and opens it
 * (S1-E16-33; boards D01 and D05 of 28 Dec 2026). "The tablet columns are accordions that can be
 * collapsed" (Robert, 28 Dec 2026).
 * Who calls it: WritePanes for the stories beside the editor, InboxPanes for the chats beside a message.
 * What it calls next: DeviceNotes, which keeps the choice; ScreenTopBar draws the button that opens
 * a closed list, through LocalBarLead.
 *
 * The menu of the app has a button and a note of its own, so closing one never closes the other.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.semantics.collapse
import androidx.compose.ui.semantics.expand
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpSize
import androidx.lifecycle.compose.LifecycleResumeEffect
import tech.ghemotoc.ui.platform.DeviceNotes
import tech.ghemotoc.ui.platform.appWindowSize
import tech.ghemotoc.ui.platform.rememberDeviceNotes
import tech.ghemotoc.ui.navigation.LocalAppleBar
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LARGEST_BAR_TITLE_SCALE
import tech.ghemotoc.ui.theme.WithTextLimit

/** True when a list fits beside the page: from the width where the app's menu can stand open. */
fun hasRoomForColumn(window: DpSize): Boolean = canOpenSideMenu(window)

/** The same for the window now. */
@Composable
internal fun hasRoomForColumn(): Boolean = hasRoomForColumn(appWindowSize())

/** Drawn at the start of a page's bar, after Back; the button that opens a closed list. Null for nothing. */
internal val LocalBarLead = compositionLocalOf<(@Composable () -> Unit)?> { null }

/**
 * Remembers on this device that the person closed a list.
 *
 * @param noteName the note's name; never change one, or everyone's list opens again.
 */
class SideColumnMemory(private val notes: DeviceNotes, private val noteName: String) {
    /** True from the tap that closed it until the one that opens it. */
    var isClosed: Boolean by mutableStateOf(notes.read(noteName) != null)
        private set

    /** The list or its page now has the button that was not there before the tap. */
    internal var wasJustTurned: Boolean = false

    /** Closes an open list, or opens a closed one. */
    fun turn() {
        isClosed = !isClosed
        wasJustTurned = true
        notes.write(noteName, if (isClosed) "yes" else null)
    }

    /** Another page with the same list may have changed the note meanwhile. */
    internal fun readAgain() {
        isClosed = notes.read(noteName) != null
    }
}

/** The memory of the list called [noteName], read again each time the page comes back. */
@Composable
internal fun rememberSideColumnMemory(noteName: String): SideColumnMemory {
    val notes = rememberDeviceNotes()
    val memory = remember(noteName) { SideColumnMemory(notes, noteName) }
    LifecycleResumeEffect(memory) {
        memory.readAgain()
        onPauseOrDispose { }
    }
    return memory
}

/**
 * The names of the list's button for screen readers.
 *
 * @property open what it says while the list is closed.
 * @property close what it says while the list is open.
 */
internal class ColumnWords(val open: String, val close: String)

/** How the list stands beside the page. */
internal enum class ColumnShown {
    /** Open or closed, as the person left it. */
    AsChosen,

    /** Open and without a button, while the page beside it is empty: closing it would leave nothing. */
    Always,

    /** Not there at all, while it has nothing to list. */
    Never,
}

/**
 * The page with the list beside it, or alone with the button that opens the list in its bar.
 *
 * @param width how wide the list is.
 * @param shown whether the person's choice counts now.
 * @param column the list; it starts with a ColumnHead, which gets the button that closes it.
 * @param page the page; its ScreenTopBar shows the button while the list is closed.
 */
@Composable
internal fun PageWithColumn(
    memory: SideColumnMemory,
    width: Dp,
    words: ColumnWords,
    modifier: Modifier = Modifier,
    shown: ColumnShown = ColumnShown.AsChosen,
    column: @Composable (closeButton: @Composable () -> Unit) -> Unit,
    page: @Composable () -> Unit,
) {
    val isOpen = shown == ColumnShown.Always || (shown == ColumnShown.AsChosen && !memory.isClosed)
    val button: (@Composable () -> Unit)? = if (shown == ColumnShown.AsChosen) ({ ColumnButton(memory, words) }) else null
    val start = WindowInsets.safeDrawing.only(WindowInsetsSides.Start)
    Row(modifier.fillMaxSize()) {
        if (isOpen) {
            // Each side is read out as a whole before the other one starts.
            Row(Modifier.fillMaxHeight().windowInsetsPadding(start).semantics { isTraversalGroup = true }) {
                // The list ends where the page begins, so the window's other edge is none of its business.
                val listEdges = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal)
                Box(Modifier.width(width).fillMaxHeight().consumeWindowInsets(listEdges)) { column { button?.invoke() } }
                VerticalDivider(color = GhemotocTokens.colors.border)
            }
        }
        val room = if (isOpen) Modifier.consumeWindowInsets(start) else Modifier
        Box(room.weight(1f).fillMaxHeight().semantics { isTraversalGroup = true }) {
            // The list and the page can't share Apple's one bar, so the page keeps its own, with the list's button.
            CompositionLocalProvider(LocalBarLead provides button.takeIf { !isOpen }, LocalAppleBar provides null, content = page)
        }
    }
}

/** The button that closes the open list and opens the closed one. */
@Composable
private fun ColumnButton(memory: SideColumnMemory, words: ColumnWords) {
    val isOpen = !memory.isClosed
    val focus = remember { FocusRequester() }
    // The pressed button has gone and this one took its place, so a keyboard goes on from here.
    LaunchedEffect(Unit) {
        if (memory.wasJustTurned) focus.requestFocus()
        memory.wasJustTurned = false
    }
    // On the button itself: TalkBack says "expanded" or "collapsed" after its name, from the action it offers.
    val state = Modifier.focusRequester(focus).semantics {
        if (isOpen) collapse { memory.turn().let { true } } else expand { memory.turn().let { true } }
    }
    IconButton(GhemotocIcons.SideList, if (isOpen) words.close else words.open, memory::turn, state)
}

/** The top of the list: its name at the start, then its buttons. */
@Composable
internal fun ColumnHead(title: String, buttons: @Composable RowScope.() -> Unit) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = GhemotocSize.bar).padding(start = GhemotocSpace.wide, end = GhemotocSpace.tiny),
        Arrangement.Start,
        Alignment.CenterVertically,
    ) {
        WithTextLimit(LARGEST_BAR_TITLE_SCALE) {
            Text(
                title,
                Modifier.weight(1f).semantics { heading() },
                style = GhemotocText.titleBar,
                color = GhemotocTokens.colors.heading,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        buttons()
    }
}
