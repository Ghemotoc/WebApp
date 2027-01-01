/*
 * The chats under the Inbox's second tab (S1-E16-23; board E12).
 * Who calls it: InboxScreen.
 * What it calls next: the routes Chat and MessageRequests.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.runtime.Composable
import kotlin.time.Clock
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.clockTime
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.LocalIsOpenRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__noMessages
import tech.ghemotoc.ui.resources.inbox__filters__messages
import tech.ghemotoc.ui.resources.inbox__filters__requests
import tech.ghemotoc.ui.resources.messages__chat__newChat
import tech.ghemotoc.ui.resources.messages__list__removed
import tech.ghemotoc.ui.resources.messages__list__you
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The list, with the requests above it while one waits. */
@Composable
internal fun ChatsPage(state: ScreenState<List<ChatRow>>, onTryAgain: () -> Unit, onNewChat: () -> Unit) {
    val navigator = LocalAppNavigator.current
    ListPageState(state, stringResource(Res.string.inbox__filters__messages), onTryAgain, { RowsSkeleton() }) { rows ->
        val (requests, chats) = rows.partition { it.isRequestToMe }
        if (rows.isEmpty()) {
            StartPage {
                StartMessage(stringResource(Res.string.appInbox__noMessages), tile = GhemotocIcons.Messages) {
                    ButtonGroup { MainButton(stringResource(Res.string.messages__chat__newChat), onNewChat) }
                }
            }
        } else {
            PageList {
                if (requests.isNotEmpty()) {
                    item(key = "requests") {
                        PageSection(top = GhemotocSpace.none) {
                            RowTo(AppRoute.MessageRequests) {
                                SettingRow(
                                    stringResource(Res.string.inbox__filters__requests),
                                    onOpen = { navigator.open(AppRoute.MessageRequests) },
                                    value = requests.size.toString(),
                                )
                            }
                        }
                    }
                }
                pageRows(chats, key = { it.handle }) { chat ->
                    val route = AppRoute.Chat(chat.handle)
                    RowTo(route) { ChatListRow(chat) { navigator.open(route) } }
                }
            }
        }
    }
}

/** A person, the first words of the newest message and when it came. */
@Composable
private fun ChatListRow(chat: ChatRow, onOpen: () -> Unit) = PersonRow(
    chat.name,
    chat.handle,
    line = previewLine(chat),
    onOpen = onOpen,
    end = chatTime(chat.lastMessageAt),
    // The chat open beside the list is being read.
    isNew = chat.isNew && !LocalIsOpenRow.current,
    linesUnder = 1,
)

/** "You: …", the words themselves, or that they are gone. */
@Composable
internal fun previewLine(chat: ChatRow): String {
    val words = chat.preview?.replace('\n', ' ') ?: return stringResource(Res.string.messages__list__removed)
    return if (chat.isFromMe) stringResource(Res.string.messages__list__you, words) else words
}

/** "10:42" for a message of today, "1 d" for an older one. */
@Composable
internal fun chatTime(timestamp: String?): RowEnd? {
    val moment = timestamp?.let { Instant.parseOrNull(it) } ?: return null
    return if (dayOf(moment) == dayOf(Clock.System.now())) RowEnd(clockTime(moment)) else timeAtEnd(timestamp)
}
