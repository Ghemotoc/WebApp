/*
 * The Inbox: notifications and chats behind two tabs (S1-E16-23; boards E11 and E12).
 * Who calls it: RouteScreen, for the route Inbox, which Home's Inbox button opens.
 * What it calls next: NotificationsPage and ChatsPage, and the routes behind their rows.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.DropdownMenu
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.MoreOptionsButton
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__markAsRead
import tech.ghemotoc.ui.resources.appInbox__notificationSettings
import tech.ghemotoc.ui.resources.common__nav__inbox
import tech.ghemotoc.ui.resources.inbox__filters__messages
import tech.ghemotoc.ui.resources.inbox__signedOut
import tech.ghemotoc.ui.resources.messages__chat__newChat
import tech.ghemotoc.ui.resources.notifications__page__markFailed
import tech.ghemotoc.ui.resources.notifications__page__title
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The two tabs, in order. */
private enum class InboxTab { Notifications, Messages }

/** The page. @param modifier size and padding from the frame. */
@Composable
fun InboxScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "inbox") { InboxViewModel(backend) }
    val notes by model.notes.loader.state.collectAsStateWithLifecycle()
    val chats by model.chats.loader.state.collectAsStateWithLifecycle()
    val notice by model.notes.notice.collectAsStateWithLifecycle()
    var tab by rememberSaveable { mutableStateOf(InboxTab.Notifications) }
    var isChoosingPerson by rememberSaveable { mutableStateOf(false) }

    // Something new may have come while the member was in a chat or in another app.
    RepeatWhileInView(model, LIST_REFRESH_MILLIS) {
        model.notes.refreshQuietly()
        model.chats.loader.refreshQuietly()
    }
    Box(modifier) {
        ListPage(
            Modifier,
            bar = {
                ScreenTopBar(stringResource(Res.string.common__nav__inbox)) {
                    if (tab == InboxTab.Messages) {
                        if (chats.hasRows()) NewChatButton { isChoosingPerson = true }
                    } else if ((notes as? ScreenState.Ready)?.value?.notes?.isNotEmpty() == true) {
                        NotificationsMenu(onMarkRead = model.notes::markAllRead)
                    }
                }
            },
            pull = pullFor(tab, model),
        ) {
            if (notes == ScreenState.Problem(DataProblem.SignedOut)) {
                StartPage { InboxSignedOut() }
            } else {
                Column {
                    InboxTabs(tab) { tab = it }
                    when (tab) {
                        InboxTab.Notifications -> NotificationsPage(notes, model.notes)
                        InboxTab.Messages -> ChatsPage(chats, model.chats.loader::tryAgain, onNewChat = { isChoosingPerson = true })
                    }
                }
            }
        }
        val line = if (notice == null) null else stringResource(Res.string.notifications__page__markFailed)
        Notice(line, model.notes::noticeShown, Modifier.align(Alignment.BottomCenter))
    }
    if (isChoosingPerson) NewChatWindow(onClose = { isChoosingPerson = false })
}

/** How often the lists are asked for while the page is in view. */
private const val LIST_REFRESH_MILLIS = 15_000L

private fun ScreenState<List<ChatRow>>.hasRows(): Boolean = this is ScreenState.Ready && value.isNotEmpty()

/** Pulling down reads the open tab again. */
@Composable
private fun pullFor(tab: InboxTab, model: InboxViewModel): PullToRefresh {
    val loader = if (tab == InboxTab.Notifications) model.notes.loader else model.chats.loader
    val isRunning by loader.isRefreshing.collectAsStateWithLifecycle()
    return PullToRefresh(isRunning, loader::refresh)
}

/** Notifications and Messages. */
@Composable
private fun InboxTabs(picked: InboxTab, onPick: (InboxTab) -> Unit) {
    val names = listOf(
        stringResource(Res.string.notifications__page__title),
        stringResource(Res.string.inbox__filters__messages),
    )
    Box(Modifier.padding(bottom = GhemotocSpace.small)) {
        PageSection(top = GhemotocSpace.small) { TabsRow(names, picked.ordinal, onPick = { onPick(InboxTab.entries[it]) }) }
    }
}

/** The plus that starts a chat. */
@Composable
private fun NewChatButton(onClick: () -> Unit) =
    IconButton(GhemotocIcons.Plus, stringResource(Res.string.messages__chat__newChat), onClick)

/** The three dots: Mark as read and Notification settings. */
@Composable
private fun NotificationsMenu(onMarkRead: () -> Unit) {
    val navigator = LocalAppNavigator.current
    BarMenu { close ->
        MenuLine(stringResource(Res.string.appInbox__markAsRead), close, onPick = onMarkRead)
        MenuLine(stringResource(Res.string.appInbox__notificationSettings), close) {
            navigator.open(AppRoute.SettingsPart(SettingsPage.Notifications))
        }
    }
}

/** What the Inbox needs, and the ways in. */
@Composable
internal fun InboxSignedOut() =
    StartMessage(stringResource(Res.string.inbox__signedOut), isWholePage = true) { JoinOrLogIn() }

/**
 * Runs [refresh] on every return to the page, and again while it stays in view.
 *
 * @param key what is refreshed.
 */
@Composable
internal fun RepeatWhileInView(key: Any, everyMillis: Long, refresh: () -> Unit) {
    val scope = rememberCoroutineScope()
    val latest by rememberUpdatedState(refresh)
    LifecycleResumeEffect(key) {
        val repeating = scope.launch {
            while (true) {
                latest()
                delay(everyMillis)
            }
        }
        onPauseOrDispose { repeating.cancel() }
    }
}

/**
 * The three dots and their menu.
 *
 * @param spokenName what a screen reader says, where a page has more than one of them.
 * @param lines gets what closes the menu.
 */
@Composable
internal fun BarMenu(spokenName: String? = null, lines: @Composable (close: () -> Unit) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    val close = { isOpen = false }
    Box {
        MoreOptionsButton(spokenName) { isOpen = true }
        DropdownMenu(expanded = isOpen, onDismissRequest = close, containerColor = GhemotocTokens.colors.paper) { lines(close) }
    }
}
