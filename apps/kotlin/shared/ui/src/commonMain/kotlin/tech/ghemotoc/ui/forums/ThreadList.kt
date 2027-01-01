/*
 * The threads of a forum or a space as rows (S1-E16-24; boards F03 and F08).
 * Who calls it: ForumScreen and SpaceScreen.
 * What it calls next: the thread's page; NewThreadWindow from the empty list's button.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import kotlin.time.Clock
import kotlin.time.Instant
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.clockTime
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__dueToday
import tech.ghemotoc.ui.resources.appForums__noThreads
import tech.ghemotoc.ui.resources.forums__header__newThread
import tech.ghemotoc.ui.resources.forums__list__locked
import tech.ghemotoc.ui.resources.forums__list__pinned
import tech.ghemotoc.ui.resources.forums__list__sortLabel
import tech.ghemotoc.ui.resources.forums__list__sort__latest
import tech.ghemotoc.ui.resources.forums__list__sort__newest
import tech.ghemotoc.ui.resources.forums__list__sort__replies
import tech.ghemotoc.ui.resources.forums__threadCount
import tech.ghemotoc.ui.resources.spaces__classPage__due
import tech.ghemotoc.ui.search.foundItems
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.stories.CountLine
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What a list of threads can do. @property startThread null for a reader who can't start one. */
internal class ThreadListActions(
    val open: (ThreadRowAnswer) -> Unit,
    val startThread: (() -> Unit)?,
    val order: (ThreadOrder) -> Unit,
    val tryAgain: () -> Unit,
    val more: () -> Unit,
)

/** "312 threads", the order at the end of the line, and the rows. @param dueDays when a class's homework is due, by thread. */
internal fun LazyListScope.threadRows(
    state: ScreenState<Listed<ThreadRowAnswer>>,
    order: ThreadOrder,
    failedTries: Int,
    actions: ThreadListActions,
    dueDays: Map<Long, String> = emptyMap(),
) {
    val total = (state as? ScreenState.Ready)?.value?.total
    if (total != 0) item(key = "threads-head") {
        PageSection(top = GhemotocSpace.small) {
            val count = total?.let { pluralStringResource(Res.plurals.forums__threadCount, it, it) }
            CountLine(count) { OrderLink(order, actions.order) }
        }
    }
    foundItems(state, failedTries, "threads", actions.tryAgain, actions.more, empty = { NoThreads(actions.startThread) }) { listed ->
        pageRows(listed.items, key = { "thread-${it.number}" }) { ThreadRow(it, dueDays[it.number]) { actions.open(it) } }
    }
}

/** Latest activity, Newest threads or Most replies. */
@Composable
private fun OrderLink(order: ThreadOrder, onPick: (ThreadOrder) -> Unit) {
    val choices = listOf(
        PickChoice(ThreadOrder.Latest, stringResource(Res.string.forums__list__sort__latest)),
        PickChoice(ThreadOrder.Newest, stringResource(Res.string.forums__list__sort__newest)),
        PickChoice(ThreadOrder.Replies, stringResource(Res.string.forums__list__sort__replies)),
    )
    PickLink(stringResource(Res.string.forums__list__sortLabel), choices, order, onPick)
}

/** An empty forum, with the way to its first thread. @param modifier room above it, where it stands in a list. */
@Composable
internal fun NoThreads(onStart: (() -> Unit)?, modifier: Modifier = Modifier.padding(top = GhemotocSpace.section)) = StartMessage(
    stringResource(Res.string.appForums__noThreads),
    modifier = modifier,
    tile = GhemotocIcons.People,
    buttons = onStart?.let { start -> { ButtonGroup { MainButton(stringResource(Res.string.forums__header__newThread), start) } } },
)

/** "New · mara.writes · 14 replies", or "Pinned · Locked · 19 replies" for a thread staff put first. */
@Composable
private fun ThreadRow(thread: ThreadRowAnswer, dueAt: String?, onOpen: () -> Unit) {
    val facts = metaLine(
        dueAt?.let { dueWords(it) },
        if (thread.isPinned) stringResource(Res.string.forums__list__pinned) else null,
        if (thread.isLocked) stringResource(Res.string.forums__list__locked) else null,
        personName(thread.author).takeUnless { thread.isPinned },
        repliesText(thread.replyCount).takeUnless { thread.isLocked && thread.replyCount == 0 },
    )
    RowTo(AppRoute.Thread(thread.number)) {
        ListRow(thread.title, facts, titleLook(), onOpen, end = timeAtEnd(thread.lastPostAt), isNew = thread.isUnread)
    }
}

/** "Due 14 January 2027", or the time on the last day. */
@Composable
private fun dueWords(dueAt: String): String? {
    val moment = Instant.parseOrNull(dueAt) ?: return null
    return if (dayOf(moment) == dayOf(Clock.System.now())) {
        stringResource(Res.string.appClasses__dueToday, clockTime(moment))
    } else {
        stringResource(Res.string.spaces__classPage__due, longDate(moment))
    }
}
