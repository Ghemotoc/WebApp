/*
 * One chat (S1-E16-23; boards E13, E13b, E13d and E13e).
 * Who calls it: RouteScreen, for the route Chat. It takes the whole phone, like the reader.
 * What it calls next: ChatMessages, ChatFootBar, BlockDialog, ReportSheet and the writer's page.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.BlockDialog
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__viewProfile
import tech.ghemotoc.ui.resources.common__actions__report
import tech.ghemotoc.ui.resources.messages__block__open
import tech.ghemotoc.ui.resources.messages__chat__notFound
import tech.ghemotoc.ui.resources.messages__deleteChat__body
import tech.ghemotoc.ui.resources.messages__deleteChat__button
import tech.ghemotoc.ui.resources.messages__deleteChat__cancel
import tech.ghemotoc.ui.resources.messages__deleteChat__confirm
import tech.ghemotoc.ui.resources.messages__deleteChat__deleting
import tech.ghemotoc.ui.resources.messages__deleteChat__failed
import tech.ghemotoc.ui.resources.messages__deleteChat__title
import tech.ghemotoc.ui.resources.messages__request__noThanks
import tech.ghemotoc.ui.state.RepeatWhileInView

/** How often the chat is asked for while it is in view. */
private const val CHAT_REFRESH_MILLIS = 5_000L

/** The windows a chat can open. */
private enum class ChatWindow { Block, Report, Delete }

/** The page. @param handle the other person's username. @param modifier size and padding from the frame. */
@Composable
fun ChatScreen(handle: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val chat = viewModel(key = "chat-$handle") { ChatViewModel(backend, handle) }.chat
    val state by chat.loader.state.collectAsStateWithLifecycle()
    val writing by chat.writing.collectAsStateWithLifecycle()
    var window by rememberSaveable { mutableStateOf<ChatWindow?>(null) }

    RepeatWhileInView(chat, CHAT_REFRESH_MILLIS, chat.loader::refreshQuietly)
    // The chat was deleted or its request declined: there is nothing left to show.
    LaunchedEffect(writing.hasLeft) { if (writing.hasLeft) navigator.back() }

    val shown = (state as? ScreenState.Ready)?.value
    val title = shown?.shownName ?: "@$handle"
    ListPage(
        modifier,
        bar = {
            ScreenTopBar(title) {
                if (shown != null) ChatMenu(shown, onNoThanks = { chat.answerRequest(RequestAnswer.NoThanks) }) { window = it }
            }
        },
        foot = shown?.let { { ChatFootBar(it, writing, chat) } },
    ) {
        if (state == ScreenState.Problem(DataProblem.NotFound)) {
            StartPage { StartMessage(stringResource(Res.string.messages__chat__notFound)) }
        } else {
            ListPageState(state, title, chat.loader::tryAgain, { RowsSkeleton() }, { InboxSignedOut() }) { ChatMessages(it) }
        }
    }
    if (shown != null) {
        ChatWindows(shown, window, writing, chat, onClose = { window = null }, onLeave = navigator::back)
    }
}

/** View profile, Report, Block and Delete chat; No thanks while the first message waits for an answer. */
@Composable
private fun ChatMenu(chat: ChatAnswer, onNoThanks: () -> Unit, open: (ChatWindow) -> Unit) {
    val navigator = LocalAppNavigator.current
    BarMenu { close ->
        if (chat.isRequestToMe) MenuLine(stringResource(Res.string.messages__request__noThanks), close, onPick = onNoThanks)
        MenuLine(stringResource(Res.string.appInbox__viewProfile), close) { navigator.open(AppRoute.Writer(chat.handle)) }
        MenuLine(stringResource(Res.string.common__actions__report), close) { open(ChatWindow.Report) }
        MenuLine(stringResource(Res.string.messages__block__open, chat.shownName), close) { open(ChatWindow.Block) }
        // Before the first message there is nothing to delete.
        if (chat.messages.isNotEmpty()) {
            MenuLine(stringResource(Res.string.messages__deleteChat__button), close) { open(ChatWindow.Delete) }
        }
    }
}

/** The window that is open, if one is. */
@Composable
private fun ChatWindows(
    chat: ChatAnswer,
    window: ChatWindow?,
    writing: ChatWriting,
    loader: ChatLoader,
    onClose: () -> Unit,
    onLeave: () -> Unit,
) = when (window) {
    null -> Unit
    ChatWindow.Block -> BlockDialog(chat.handle, onClose, onBlocked = onLeave)
    ChatWindow.Report -> ReportSheet(ReportedItem(ReportableType.PROFILE, chat.handle, "@${chat.handle}"), onClose)
    ChatWindow.Delete -> DeleteChatWindow(chat.shownName, writing, onDelete = loader::deleteChat) {
        loader.forgetFailure()
        onClose()
    }
}

/** Asks before the chat leaves the Inbox. */
@Composable
private fun DeleteChatWindow(name: String, writing: ChatWriting, onDelete: () -> Unit, onClose: () -> Unit) {
    val confirm = if (writing.isSaving) Res.string.messages__deleteChat__deleting else Res.string.messages__deleteChat__confirm
    WindowPage(
        stringResource(Res.string.messages__deleteChat__title, name),
        onClose,
        buttons = {
            MainButton(stringResource(confirm), onDelete, isResting = writing.isSaving)
            QuietButton(stringResource(Res.string.messages__deleteChat__cancel), onClose)
        },
    ) {
        WindowText(stringResource(Res.string.messages__deleteChat__body, name))
        if (writing.hasAnswerFailed) ProblemLine(stringResource(Res.string.messages__deleteChat__failed))
    }
}
