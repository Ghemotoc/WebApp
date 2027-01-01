/*
 * The chats beside the open one on a window of 1000 or wider (S1-E16-34; boards E12, E12b, E13, E13f
 * and X27 for tablets, 28 Dec 2026).
 * Who calls it: InboxScreen and InboxPage.
 * What it calls next: PageWithColumn, ChatColumn, ChatScreen and RequestsScreen.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BesideList
import tech.ghemotoc.ui.components.ColumnShown
import tech.ghemotoc.ui.components.ColumnWords
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.OpenPage
import tech.ghemotoc.ui.components.PageWithColumn
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.rememberSideColumnMemory
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__closeChats
import tech.ghemotoc.ui.resources.appInbox__openChats
import tech.ghemotoc.ui.resources.messages__chat__pickTitle
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize

/** The note that says the member closed the list; never change it, or everyone's list opens again. */
private const val CLOSED_NOTE = "inbox-chats-closed"

/** What the list of chats can ask of the Inbox. @property onTab another tab was picked. @property onNewChat the plus. */
internal class InboxActions(val onTab: (InboxTab) -> Unit, val onNewChat: () -> Unit)

/**
 * The chats and the page beside them.
 *
 * @param page the chat, or the requests, that is open.
 * @param isOnTop true when another page opened this one, so there is a Back beside the missing list.
 */
@Composable
internal fun InboxPanes(model: InboxViewModel, page: OpenPage, isOnTop: Boolean, modifier: Modifier, actions: InboxActions) {
    val chats by model.chats.loader.state.collectAsStateWithLifecycle()
    val route = page.route
    val shown = when {
        // The first message to somebody: the list comes with the first chat in it.
        isOnTop && !chats.hasRows() -> ColumnShown.Never
        route == null -> ColumnShown.Always
        else -> ColumnShown.AsChosen
    }
    PageWithColumn(
        rememberSideColumnMemory(CLOSED_NOTE),
        GhemotocSize.chatColumn,
        ColumnWords(stringResource(Res.string.appInbox__openChats), stringResource(Res.string.appInbox__closeChats)),
        modifier,
        shown,
        column = { closeButton -> ChatColumn(model, route, page::show, actions, closeButton) },
    ) {
        BesideList(route, page, "beside-chats", isBeside = { it is AppRoute.Chat || it == AppRoute.MessageRequests }) {
            if (route == null) {
                PickAChat()
            } else {
                BesideChats(route, Modifier, onLeave = { page.show(null) }, onChanged = model.chats::reloadAfterChange)
            }
        }
    }
}

/** What stands beside the chats until one is opened. */
@Composable
private fun PickAChat() = ListPage(Modifier, bar = { ScreenTopBar() }) {
    StartPage { StartMessage(stringResource(Res.string.messages__chat__pickTitle), tile = GhemotocIcons.Messages) }
}

/** A chat or the requests. @param onLeave the chat is gone; null goes back. @param onChanged the list of chats is out of date. */
@Composable
internal fun BesideChats(route: AppRoute, modifier: Modifier, onLeave: (() -> Unit)? = null, onChanged: () -> Unit = {}) {
    when (route) {
        is AppRoute.Chat -> ChatScreen(route.handle, modifier, onLeave, onChanged)
        AppRoute.MessageRequests -> RequestsScreen(modifier, onChanged)
        else -> Unit
    }
}
