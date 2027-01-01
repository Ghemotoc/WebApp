/*
 * What the menu at the side of a tablet knows (S1-E16-18g): whether it is open, how much is new in the
 * Inbox, which story to continue and who is logged in (S1-E16-53).
 * Who calls it: PhoneFrame.
 * What it calls next: DeviceNotes, which keeps that the person closed it; the Inbox count and the
 * story to continue in :shared:ui.
 */
package tech.ghemotoc.android.frame

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.unit.DpSize
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.OwnProfile
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.canOpenSideMenu
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper
import tech.ghemotoc.ui.continuing.storyToContinue
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.inbox.InboxCountViewModel
import tech.ghemotoc.ui.inbox.KeepInboxCounted
import tech.ghemotoc.ui.inbox.read
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.menu.MenuAccount
import tech.ghemotoc.ui.menu.MenuShelves
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.MenuPage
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
 * @property isVisitor nobody is logged in: no Inbox, no Together and "Log in" at the foot.
 * @property inboxCount how many new things wait in the Inbox, or null for a visitor, who has none.
 * @property toContinue the story to go on with, or null.
 * @property shelves the shelves opened last.
 */
class SideMenuState(
    val isVisitor: Boolean,
    val inboxCount: Int?,
    val toContinue: ContinueReadingAnswer?,
    val shelves: MenuShelfState,
)

/** Keeps the shelves opened last for as long as the app's window lives. */
class MenuShelvesViewModel(backend: GhemotocBackend, notes: DeviceNotes) : ViewModel() {
    /** The shelves, in the order of the menu. */
    val shelves = MenuShelves(viewModelScope, backend.session.signInState, LibraryRepository(backend.calls), notes)
}

/** The shelves of a tablet's menu, or null on a phone, which never asks the database for them. */
@Composable
internal fun rememberMenuShelves(isPhone: Boolean, openPage: MenuPage?): MenuShelves? {
    if (isPhone) return null
    val backend = LocalGhemotocBackend.current
    val notes = rememberDeviceNotes()
    val shelves = viewModel { MenuShelvesViewModel(backend, notes) }.shelves
    // A shelf made on the website shows once another page opens.
    LaunchedEffect(openPage) { shelves.refresh() }
    return shelves
}

/** Holds the member's name for the menu's foot for as long as the app's window lives. */
class MenuAccountViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The name and the circle. */
    val account = MenuAccount(viewModelScope, backend.session.signInState, backend.myProfile)
}

/**
 * The member's name and circle, or null until they are read. Only a menu on screen asks for them.
 *
 * @param openPage the page that is open: each time another one opens, a changed name is read again.
 */
@Composable
internal fun rememberMenuAccount(openPage: MenuPage?): OwnProfile? {
    val backend = LocalGhemotocBackend.current
    val account = viewModel { MenuAccountViewModel(backend) }.account
    val state by account.state.collectAsStateWithLifecycle()
    LaunchedEffect(openPage) { account.refreshQuietly() }
    return (state as? ScreenState.Ready)?.value
}

/**
 * Follows what changes.
 *
 * @param keeper knows the story to continue.
 * @param isVisitor nobody is logged in.
 * @param shelves the shelves of the menu, or null on a phone.
 * @param route the screen on top, which says whether a shelf is open.
 */
@Composable
fun rememberSideMenuState(
    keeper: ContinueReadingKeeper,
    isVisitor: Boolean,
    shelves: MenuShelves?,
    route: AppRoute?,
): SideMenuState {
    val backend = LocalGhemotocBackend.current
    val inbox = viewModel { InboxCountViewModel(backend) }.inbox
    val count by inbox.count.collectAsStateWithLifecycle()
    KeepInboxCounted(inbox)
    val rows = shelves?.shown?.collectAsStateWithLifecycle()?.value.orEmpty()
    val openId = (route as? AppRoute.Shelf)?.shelfId
    val shelfState = MenuShelfState(rows, openId, shelves?.isFolded == true) { shelves?.turnFold() }
    return SideMenuState(isVisitor, count, storyToContinue(keeper), shelfState)
}
