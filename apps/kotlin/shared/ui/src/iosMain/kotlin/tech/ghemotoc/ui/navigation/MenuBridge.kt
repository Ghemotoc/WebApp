/*
 * The bridge between the iPad's menu, which SwiftUI draws, and what the app knows (S1-E16-53, 54, 57).
 * Who calls it: RootTabView.swift and PadMenuParts.swift, as MenuBridgeKt.<name>. An iPhone only asks
 * whether somebody is logged in, for the name of its fourth tab.
 * What it calls next: the keepers in ui/menu and ui/inbox, MenuFoot for the foot, and hostedScreen() for
 * a shelf's own page.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.window.ComposeUIViewController
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.filter
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.launch
import platform.UIKit.UIDevice
import platform.UIKit.UIUserInterfaceIdiomPad
import platform.UIKit.UIViewController
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.continuing.LocalContinueReading
import tech.ghemotoc.ui.continuing.storyToContinue
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.data.backendForScreens
import tech.ghemotoc.ui.inbox.InboxCountLoader
import tech.ghemotoc.ui.inbox.InboxCountRepository
import tech.ghemotoc.ui.inbox.badgeText
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.menu.MenuAccount
import tech.ghemotoc.ui.menu.MenuFoot
import tech.ghemotoc.ui.menu.MenuFootState
import tech.ghemotoc.ui.menu.MenuShelf
import tech.ghemotoc.ui.menu.MenuShelves
import tech.ghemotoc.ui.menu.rememberLogOut
import tech.ghemotoc.ui.platform.DefaultsNotes
import tech.ghemotoc.ui.teamtexts.FollowTeamTexts
import tech.ghemotoc.ui.theme.GhemotocTheme

/** What the menu of an iPad keeps up to date, one for the whole app. */
internal class PadMenu(backend: GhemotocBackend) {
    private val scope = MainScope()
    private val signIn = backend.session.signInState

    /** The shelves opened last. */
    val shelves = MenuShelves(scope, signIn, LibraryRepository(backend.calls), DefaultsNotes)

    /** The name at the foot. */
    val account = MenuAccount(scope, signIn, backend.myProfile)

    /** The number on Inbox. */
    val inbox = InboxCountLoader(scope, signIn, InboxCountRepository(backend.calls))

    init {
        // An app opened without internet knows no name, number or shelf. The story to continue is asked
        // for again once Home has loaded (catchUp); when it arrives, the connection is back.
        scope.launch {
            var hadFailed = false
            continueReading.state.collect { state ->
                if (hadFailed && state is ScreenState.Ready) refresh()
                hadFailed = state is ScreenState.Problem
            }
        }
    }

    /** Reads everything again; what can't be read stays as it was. */
    fun refresh() {
        shelves.refresh()
        account.refreshQuietly()
        inbox.refresh()
    }
}

/** The iPad's menu, or null on an iPhone, so an iPhone never asks the database for it. */
internal val padMenu: PadMenu? by lazy {
    if (UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad) PadMenu(backendForScreens) else null
}

/** True while Profile, or a visitor's "Log in" page, is the open place. The foot marks its row. */
private var isProfileOpen by mutableStateOf(false)

/**
 * What SwiftUI draws in the tabs and in the menu.
 *
 * @property isVisitor nobody is logged in.
 * @property inboxBadge "1" to "9" or "9+", or null for nothing new.
 * @property shelves the rows under "Shelves", from the top; none on an iPhone.
 */
data class MenuShown(val isVisitor: Boolean, val inboxBadge: String?, val shelves: List<MenuShelf>)

/**
 * Hands the menu to Swift now and each time it changes, for the app's life. It says nothing until the
 * saved login is read, so a member never sees a visitor's menu first.
 */
fun watchMenu(onMenu: (MenuShown) -> Unit) {
    val signIn = backendForScreens.session.signInState.filter { it != SignInState.Checking }
    val shelves = padMenu?.shelves?.shown ?: flowOf(emptyList())
    val count = padMenu?.inbox?.count ?: flowOf(null)
    MainScope().launch {
        combine(signIn, shelves, count) { state, rows, unread ->
            MenuShown(state != SignInState.SignedIn, unread?.let(::badgeText), rows)
        }.distinctUntilChanged().collect { onMenu(it) }
    }
}

/**
 * The member opened a place. The menu then reads its numbers and names again.
 *
 * @param isProfile true for Profile itself, false for Settings, which marks nothing in the menu.
 */
fun menuPlaceOpened(isProfile: Boolean) {
    isProfileOpen = isProfile
    padMenu?.refresh()
    continueReading.catchUp()
}

/** The key of Settings, so Swift never types a route. */
fun settingsRouteKey(): String = AppRoute.Settings.key

/** The name beside the emblem at the top of the menu. */
fun wordmark(): String = GhemotocBrand.productName

/**
 * A UIKit view controller for one shelf, opened from the menu.
 *
 * @param openRouteKey pushes a screen onto the shelf's stack, given its route key.
 * @param goBack pops the top screen off that stack.
 */
fun MenuShelfViewController(
    shelfId: String,
    openRouteKey: (String) -> Unit,
    goBack: () -> Unit,
    appleBar: AppleBar,
    onBar: (AppleBarShown) -> Unit,
): UIViewController =
    hostedPlace(PhoneNavigator(openRouteKey, goBack), appleBar, onBar) { OwnPage(AppRoute.Shelf(shelfId), hasMenu = true) }

/**
 * A UIKit view controller for the foot of the menu: the story to continue, the account, Settings and
 * Log out.
 *
 * @param openRouteKey opens the chapter on the open place.
 * @param openProfile opens Profile, or a visitor's "Log in" page.
 * @param openSettings opens Settings.
 * @param onHeight hears how high the foot is, in Apple's points, now and each time it changes.
 */
@OptIn(ExperimentalComposeUiApi::class)
fun MenuFootViewController(
    openRouteKey: (String) -> Unit,
    openProfile: () -> Unit,
    openSettings: () -> Unit,
    onHeight: (Double) -> Unit,
): UIViewController = ComposeUIViewController(configure = { opaque = false }) {
    GhemotocTheme {
        CompositionLocalProvider(
            LocalGhemotocBackend provides backendForScreens,
            LocalContinueReading provides continueReading,
            LocalAppNavigator provides PhoneNavigator(openRouteKey, goBack = {}),
        ) {
            FollowTeamTexts()
            val density = LocalDensity.current
            // The foot takes the height it needs, whatever room SwiftUI gives it, and then says how much.
            MenuFoot(
                footState(),
                rememberLogOut(),
                openProfile,
                openSettings,
                Modifier
                    .fillMaxWidth()
                    .wrapContentHeight(Alignment.Top, unbounded = true)
                    .onSizeChanged { size -> onHeight(with(density) { size.height.toDp().value.toDouble() }) },
            )
        }
    }
}

/** What the foot shows now. While the login is still being read it shows a member's rows. */
@Composable
private fun footState(): MenuFootState {
    val signIn by backendForScreens.session.signInState.collectAsStateWithLifecycle(SignInState.Checking)
    val account = padMenu?.account?.state?.collectAsStateWithLifecycle()?.value
    return MenuFootState(
        isVisitor = signIn == SignInState.SignedOut,
        account = (account as? ScreenState.Ready)?.value,
        isProfileOpen = isProfileOpen,
        toContinue = storyToContinue(continueReading),
    )
}
