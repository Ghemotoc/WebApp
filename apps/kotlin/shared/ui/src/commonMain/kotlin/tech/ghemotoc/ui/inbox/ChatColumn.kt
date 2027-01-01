/*
 * The chats in a list beside the open one (S1-E16-34; boards E12, E13 and X27 for tablets).
 * Who calls it: InboxPanes.
 * What it calls next: PersonRow and SettingRow, as the Inbox's own page does.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ColumnHead
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__nav__inbox
import tech.ghemotoc.ui.resources.inbox__filters__messages
import tech.ghemotoc.ui.resources.inbox__filters__requests
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A longer message ends in "…"; a screen reader still reads the whole preview. */
private const val MESSAGE_LINES = 2

/**
 * The list.
 *
 * @param open the page beside it, whose row is marked, or null.
 * @param onOpen called with the page of the row the member tapped.
 * @param closeButton the button that closes the list; it draws nothing while no chat is open.
 */
@Composable
internal fun ChatColumn(
    model: InboxViewModel,
    open: AppRoute?,
    onOpen: (AppRoute) -> Unit,
    actions: InboxActions,
    closeButton: @Composable () -> Unit,
) {
    val state by model.chats.loader.state.collectAsStateWithLifecycle()
    ListPage(
        Modifier,
        bar = {
            ColumnHead(stringResource(Res.string.common__nav__inbox)) {
                NewChatButton(actions.onNewChat)
                closeButton()
            }
        },
        pull = pullFor(InboxTab.Messages, model),
    ) {
        Column {
            InboxTabs(InboxTab.Messages, isBeside = true, actions.onTab)
            ListPageState(state, stringResource(Res.string.inbox__filters__messages), model.chats.loader::tryAgain, { RowsSkeleton() }) {
                ChatList(it, open, onOpen)
            }
        }
    }
}

/** The requests while one waits, or while their page is open, then the chats. */
@Composable
private fun ChatList(rows: List<ChatRow>, open: AppRoute?, onOpen: (AppRoute) -> Unit) {
    val (requests, chats) = rows.partition { it.isRequestToMe }
    val isRequestsOpen = open == AppRoute.MessageRequests
    LazyColumn(Modifier.fillMaxSize().selectableGroup()) {
        // The last answered request leaves the row until another chat is opened, so nothing jumps away.
        if (requests.isNotEmpty() || isRequestsOpen) {
            item(key = "requests") {
                RowBeside(isRequestsOpen, hasLine = chats.isNotEmpty(), onTap = { onOpen(AppRoute.MessageRequests) }) {
                    RequestsLine(requests.size)
                }
            }
        }
        itemsIndexed(chats, key = { _, chat -> chat.handle }) { index, chat ->
            val route = AppRoute.Chat(chat.handle)
            RowBeside(open == route, hasLine = index < chats.lastIndex, onTap = { onOpen(route) }) {
                PersonRow(
                    chat.name,
                    chat.handle,
                    line = previewLine(chat),
                    onOpen = null,
                    end = chatTime(chat.lastMessageAt),
                    // The open chat is being read, whatever the last reading of the list said.
                    isNew = chat.isNew && open != route,
                    linesUnder = if (hasLargeText()) Int.MAX_VALUE else MESSAGE_LINES,
                )
            }
        }
        item(key = "foot") { PageFoot() }
    }
}

/** "Requests" and how many wait. */
@Composable
private fun RequestsLine(count: Int) = ListRow(
    stringResource(Res.string.inbox__filters__requests),
    line = null,
    look = RowLook(GhemotocText.body, GhemotocTokens.colors.heading, GhemotocText.meta),
    onOpen = null,
    end = if (count > 0) RowEnd(count.toString()) else null,
    after = { if (!hasLargeText()) ForwardArrow() },
)

/** A row as wide as the list; the open one has the color of a box and says that it is selected. */
@Composable
private fun RowBeside(isOpen: Boolean, hasLine: Boolean, onTap: () -> Unit, row: @Composable () -> Unit) = Box(
    Modifier
        .padding(horizontal = GhemotocSpace.small)
        .fillMaxWidth()
        .clip(RoundedCornerShape(GhemotocRadii.field))
        .background(if (isOpen) GhemotocTokens.colors.surfaceBox else Color.Transparent)
        .selectable(selected = isOpen, onClick = onTap)
        .padding(horizontal = GhemotocSpace.medium),
) {
    CompositionLocalProvider(LocalHasLineUnder provides (hasLine && !isOpen), content = row)
}
