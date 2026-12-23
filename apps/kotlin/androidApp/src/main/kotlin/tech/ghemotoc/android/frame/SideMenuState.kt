/*
 * What the menu at the side of a tablet knows (S1-E16-18g): whether it is open, how much is new in the
 * Inbox and which story to continue.
 * Who calls it: PhoneFrame.
 * What it calls next: DeviceNotes, which keeps that the person closed it; the Inbox count and the
 * story to continue in :shared:ui.
 */
package tech.ghemotoc.android.frame

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.unit.DpSize
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.ui.components.canOpenSideMenu
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.continuing.FollowReading
import tech.ghemotoc.ui.continuing.storyToContinue
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.inbox.InboxCountViewModel
import tech.ghemotoc.ui.inbox.KeepInboxCounted
import tech.ghemotoc.ui.inbox.read
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.SideMenu
import tech.ghemotoc.ui.platform.DeviceNotes
import tech.ghemotoc.ui.platform.rememberDeviceNotes

/** The note's name; never change it, or everyone's menu opens again. */
private const val CLOSED_NOTE = "side-menu-closed"

/** Remembers on this device that the person closed the menu. */
class SideMenuMemory(private val notes: DeviceNotes) {
    /** True from the tap that closed it until the one that opens it. */
    var isClosed: Boolean by mutableStateOf(notes.read(CLOSED_NOTE) != null)
        private set

    /** Closes an open menu, or opens a closed one. */
    fun turn() {
        isClosed = !isClosed
        notes.write(CLOSED_NOTE, if (isClosed) "yes" else null)
    }
}

/** The menu's memory, read once when the app opens. */
@Composable
fun rememberSideMenuMemory(): SideMenuMemory {
    val notes = rememberDeviceNotes()
    return remember { SideMenuMemory(notes) }
}

/**
 * The menu for a [window]: open until the person closes it, narrow where it has no room to be open.
 *
 * @param isClosed the person closed it.
 */
fun sideMenuFor(window: DpSize, isClosed: Boolean): SideMenu = when {
    !hasSideMenu(window) -> SideMenu.None
    canOpenSideMenu(window) && !isClosed -> SideMenu.Open
    else -> SideMenu.Narrow
}

/**
 * What the menu shows beside its pages.
 *
 * @property inboxCount how many new things wait in the Inbox, or null for a visitor, who has none.
 * @property toContinue the story to go on with, or null.
 */
class SideMenuState(val inboxCount: Int?, val toContinue: ContinueReadingAnswer?)

/** Follows both. @param route the screen on top of a page, or null for the page's first screen. */
@Composable
fun rememberSideMenuState(route: AppRoute?): SideMenuState {
    val backend = LocalGhemotocBackend.current
    val inbox = viewModel { InboxCountViewModel(backend) }.inbox
    val count by inbox.count.collectAsStateWithLifecycle()
    KeepInboxCounted(inbox)
    val keeper = viewModel { ContinueReadingViewModel(backend) }.keeper
    FollowReading(route, keeper)
    return SideMenuState(count, storyToContinue(keeper))
}
