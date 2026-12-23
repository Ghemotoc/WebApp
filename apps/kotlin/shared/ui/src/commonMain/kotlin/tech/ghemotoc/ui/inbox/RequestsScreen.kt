/*
 * First messages from people the member doesn't follow (S1-E16-23; board X27).
 * Who calls it: RouteScreen, for the route MessageRequests.
 * What it calls next: RequestsLoader for the answers, BlockDialog and ReportSheet.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.data.clockTime
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.Notice
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PostRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.BlockDialog
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__noRequests
import tech.ghemotoc.ui.resources.appInbox__requestsHint
import tech.ghemotoc.ui.resources.appLibrary__delete
import tech.ghemotoc.ui.resources.common__actions__report
import tech.ghemotoc.ui.resources.inbox__filters__requests
import tech.ghemotoc.ui.resources.inbox__request__accept
import tech.ghemotoc.ui.resources.inbox__request__acceptName
import tech.ghemotoc.ui.resources.inbox__request__failed
import tech.ghemotoc.ui.resources.inbox__row__saidNoThanks
import tech.ghemotoc.ui.resources.messages__block__open
import tech.ghemotoc.ui.resources.messages__chat__moreFor
import tech.ghemotoc.ui.resources.messages__chat__reportLabel
import tech.ghemotoc.ui.resources.messages__request__deleted
import tech.ghemotoc.ui.resources.messages__request__noThanks
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param modifier size and padding from the frame. */
@Composable
fun RequestsScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val requests = viewModel(key = "message-requests") { RequestsViewModel(backend) }.requests
    val state by requests.loader.state.collectAsStateWithLifecycle()
    val notice by requests.notice.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.inbox__filters__requests)
    LifecycleResumeEffect(requests) {
        requests.loader.refreshQuietly()
        onPauseOrDispose { }
    }
    // An accepted request is a chat, and the next thing is to answer it.
    LaunchedEffect(notice) {
        val (what, request) = notice ?: return@LaunchedEffect
        if (what != InboxNotice.RequestAccepted) return@LaunchedEffect
        requests.noticeShown()
        navigator.open(AppRoute.Chat(request.handle))
    }
    Box(modifier) {
        ListPage(Modifier, bar = { ScreenTopBar(title) }) {
            ListPageState(state, title, requests.loader::tryAgain, { RowsSkeleton() }, { InboxSignedOut() }) { rows ->
                if (rows.isEmpty()) {
                    StartPage { StartMessage(stringResource(Res.string.appInbox__noRequests)) }
                } else {
                    RequestList(rows, requests)
                }
            }
        }
        val line = notice?.let { (what, request) -> noticeWords(what, request.name) }
        Notice(line, requests::noticeShown, Modifier.align(Alignment.BottomCenter), event = notice)
    }
}

/** What became of an answer; an accepted request needs no words, because its chat opens. */
@Composable
private fun noticeWords(what: InboxNotice, name: String): String? = when (what) {
    InboxNotice.RequestAccepted -> null
    InboxNotice.RequestDeleted -> stringResource(Res.string.messages__request__deleted, name)
    InboxNotice.SaidNoThanks -> stringResource(Res.string.inbox__row__saidNoThanks)
    InboxNotice.NotMarked, InboxNotice.NotSaved -> stringResource(Res.string.inbox__request__failed)
}

/** The line about who they are from, then every request. */
@Composable
private fun RequestList(rows: List<RequestContent>, requests: RequestsLoader) {
    var toBlock by rememberSaveable { mutableStateOf<String?>(null) }
    var toReport by remember { mutableStateOf<ReportedItem?>(null) }
    PageList {
        item(key = "hint") { PageSection(top = GhemotocSpace.tiny) { CenteredHint(stringResource(Res.string.appInbox__requestsHint)) } }
        pageRows(rows, key = { it.row.handle }) { request ->
            val item = reportedMessage(request.row.handle, request.row.name, request.message)
            RequestRow(
                request,
                onAnswer = { requests.answer(request.row, it) },
                onBlock = { toBlock = request.row.handle },
                onReport = { toReport = item },
            )
        }
    }
    toBlock?.let { handle ->
        BlockDialog(handle, onClose = { toBlock = null }, onBlocked = {
            toBlock = null
            requests.loader.tryAgain()
        })
    }
    toReport?.let { ReportSheet(it, onClose = { toReport = null }) }
}

/** One request: who, when, the whole message, and what can be done with it. */
@Composable
private fun RequestRow(request: RequestContent, onAnswer: (RequestAnswer) -> Unit, onBlock: () -> Unit, onReport: () -> Unit) {
    val name = request.row.name
    PostRow(name, chatTime(request.row.lastMessageAt), request.message?.body ?: request.row.preview) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            FlowRow(Modifier.weight(1f), horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                QuietButton(
                    stringResource(Res.string.inbox__request__accept),
                    onClick = { onAnswer(RequestAnswer.Accept) },
                    spokenText = stringResource(Res.string.inbox__request__acceptName, name),
                    isSmall = true,
                )
                QuietButton(stringResource(Res.string.appLibrary__delete), onClick = { onAnswer(RequestAnswer.Delete) }, isSmall = true)
            }
            BarMenu(moreFor(request)) { close ->
                MenuLine(stringResource(Res.string.messages__request__noThanks), close) { onAnswer(RequestAnswer.NoThanks) }
                MenuLine(stringResource(Res.string.messages__block__open, name), close, onPick = onBlock)
                MenuLine(stringResource(Res.string.common__actions__report), close, onPick = onReport)
            }
        }
    }
}

/** "More for mira, 10:42", so that a screen reader tells the rows' dots apart. */
@Composable
private fun moreFor(request: RequestContent): String {
    val time = chatTime(request.row.lastMessageAt)?.spoken.orEmpty()
    return stringResource(Res.string.messages__chat__moreFor, request.row.name, time)
}

/** A quiet line in the middle of the page. */
@Composable
internal fun CenteredHint(text: String, modifier: Modifier = Modifier) = Text(
    text,
    modifier.fillMaxWidth(),
    style = GhemotocText.meta,
    color = GhemotocTokens.colors.meta,
    textAlign = TextAlign.Center,
)

/** What a report is about: the message, or the person when the message can't be named. */
@Composable
internal fun reportedMessage(handle: String, name: String, message: MessageAnswer?): ReportedItem {
    val moment = message?.at?.let { Instant.parseOrNull(it) }
    if (message == null || moment == null) return ReportedItem(ReportableType.PROFILE, handle, "@$handle")
    val label = stringResource(Res.string.messages__chat__reportLabel, name, clockTime(moment))
    return ReportedItem(ReportableType.MESSAGE, message.id, label)
}
