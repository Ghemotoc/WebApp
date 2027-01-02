/*
 * The Inbox: notifications and chats behind two tabs (S1-E16-23; boards E11 and E12), with the open
 * chat beside the others from 1000 wide (S1-E16-34).
 * Who calls it: RouteScreen, for the routes Inbox, Chat and MessageRequests.
 * What it calls next: NotificationsPage, ChatsPage and InboxPanes, and the routes behind their rows.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.OpenAloneWhenNarrow
import tech.ghemotoc.ui.components.OpenPage
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PullToRefresh
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.hasRoomForColumn
import tech.ghemotoc.ui.components.rememberOpenPage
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
import tech.ghemotoc.ui.state.RepeatWhileInView
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The two tabs, in order. */
internal enum class InboxTab { Notifications, Messages }

/** The page. @param modifier size and padding from the frame. */
@Composable
fun InboxScreen(modifier: Modifier = Modifier) {
    val tab = rememberSaveable { mutableStateOf(InboxTab.Notifications) }
    InboxParts(tab, rememberOpenPage(first = null), isOnTop = false, modifier)
}

/**
 * A chat or the requests opened on top of another page: with the chats beside it where there is room.
 *
 * @param first the page it opens on; the member may move to another chat from the list.
 */
@Composable
fun InboxPage(first: AppRoute, modifier: Modifier = Modifier) {
    val tab = rememberSaveable { mutableStateOf(InboxTab.Messages) }
    val page = rememberOpenPage(first)
    val route = page.route
    if (route != null && tab.value == InboxTab.Messages && !hasRoomForColumn()) {
        BesideChats(route, modifier)
    } else {
        InboxParts(tab, page, isOnTop = true, modifier)
    }
}

/**
 * The lists, and a chat beside them where there is room.
 *
 * @param page the chat, or the requests, that is open beside the chats.
 * @param isOnTop true when another page opened this one, so Back leaves it.
 */
@Composable
private fun InboxParts(tab: MutableState<InboxTab>, page: OpenPage, isOnTop: Boolean, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "inbox") { InboxViewModel(backend) }
    val chats by model.chats.loader.state.collectAsStateWithLifecycle()
    var isChoosingPerson by rememberSaveable { mutableStateOf(false) }
    val hasRoom = hasRoomForColumn()
    val isMessages = tab.value == InboxTab.Messages

    // Something new may have come while the member was in a chat or in another app.
    RepeatWhileInView(model, LIST_REFRESH_MILLIS) {
        model.notes.refreshQuietly()
        model.chats.loader.refreshQuietly()
    }
    if (!isOnTop) OpenAloneWhenNarrow(hasRoom, page, isShown = isMessages)
    if (hasRoom && isMessages && (page.route != null || chats.hasRows())) {
        InboxPanes(model, page, isOnTop, modifier, InboxActions(onTab = { tab.value = it }, onNewChat = { isChoosingPerson = true }))
    } else {
        InboxLists(model, tab, modifier) { isChoosingPerson = true }
    }
    if (isChoosingPerson) {
        NewChatWindow(onClose = { isChoosingPerson = false }) { handle ->
            val chat = AppRoute.Chat(handle)
            // Without a list to stand beside, the first chat is a page with Back.
            if (hasRoom && chats.hasRows()) page.show(chat) else navigator.open(chat)
        }
    }
}

/** One list at a time, as on a phone. */
@Composable
private fun InboxLists(model: InboxViewModel, tab: MutableState<InboxTab>, modifier: Modifier, onNewChat: () -> Unit) {
    val notes by model.notes.loader.state.collectAsStateWithLifecycle()
    val chats by model.chats.loader.state.collectAsStateWithLifecycle()
    val notice by model.notes.notice.collectAsStateWithLifecycle()
    Box(modifier) {
        ListPage(
            Modifier,
            bar = {
                ScreenTopBar(stringResource(Res.string.common__nav__inbox)) {
                    if (tab.value == InboxTab.Messages) {
                        // Also without a chat: the empty page has no button of its own (S1-E16-80).
                        if (chats is ScreenState.Ready) NewChatButton(onNewChat)
                    } else if ((notes as? ScreenState.Ready)?.value?.notes?.isNotEmpty() == true) {
                        NotificationsMenu(onMarkRead = model.notes::markAllRead)
                    }
                }
            },
            pull = pullFor(tab.value, model),
        ) {
            if (notes == ScreenState.Problem(DataProblem.SignedOut)) {
                StartPage { InboxSignedOut() }
            } else {
                Column {
                    InboxTabs(tab.value) { tab.value = it }
                    when (tab.value) {
                        InboxTab.Notifications -> NotificationsPage(notes, model.notes)
                        InboxTab.Messages -> ChatsPage(chats, model.chats.loader::tryAgain)
                    }
                }
            }
        }
        val line = if (notice == null) null else stringResource(Res.string.notifications__page__markFailed)
        Notice(line, model.notes::noticeShown, Modifier.align(Alignment.BottomCenter))
    }
}

/** How often the lists are asked for while the page is in view. */
private const val LIST_REFRESH_MILLIS = 15_000L

/** True once there is a chat or a request to list. */
internal fun ScreenState<List<ChatRow>>.hasRows(): Boolean = this is ScreenState.Ready && value.isNotEmpty()

/** Pulling down reads the open tab again. */
@Composable
internal fun pullFor(tab: InboxTab, model: InboxViewModel): PullToRefresh {
    val loader = if (tab == InboxTab.Notifications) model.notes.loader else model.chats.loader
    val isRunning by loader.isRefreshing.collectAsStateWithLifecycle()
    return PullToRefresh(isRunning, loader::refresh)
}

/** Notifications and Messages. @param isBeside true in the list beside a chat, which has narrower margins than a page. */
@Composable
internal fun InboxTabs(picked: InboxTab, isBeside: Boolean = false, onPick: (InboxTab) -> Unit) {
    val names = listOf(
        stringResource(Res.string.notifications__page__title),
        stringResource(Res.string.inbox__filters__messages),
    )
    val tabs = @Composable { TabsRow(names, picked.ordinal, onPick = { onPick(InboxTab.entries[it]) }) }
    if (isBeside) {
        Box(Modifier.padding(horizontal = GhemotocSpace.wide, vertical = GhemotocSpace.small)) { tabs() }
    } else {
        Box(Modifier.padding(bottom = GhemotocSpace.small)) { PageSection(top = GhemotocSpace.small, content = tabs) }
    }
}

/** The plus that starts a chat. */
@Composable
internal fun NewChatButton(onClick: () -> Unit) =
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
    StartMessage(stringResource(Res.string.inbox__signedOut)) { JoinOrLogIn() }
