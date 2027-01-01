/*
 * The comments of a chapter, each with its replies under it (S1-E16-36; board X13).
 * Who calls it: CommentsScreen, and NotesWindow for the notes on a paragraph.
 * What it calls next: PostRow and PostText for each comment, CommentReactionRow, CommentsLoader
 * for what can be done with one, the writer's page.
 */
package tech.ghemotoc.ui.comments

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.core.rules.keptApart
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.components.PostRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.forums.PostText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.notes.oneLine
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__takeBackDownvote
import tech.ghemotoc.ui.resources.appInbox__viewProfile
import tech.ghemotoc.ui.resources.appReader__moreForComment
import tech.ghemotoc.ui.resources.comments__comment__delete
import tech.ghemotoc.ui.resources.comments__comment__deleted
import tech.ghemotoc.ui.resources.comments__comment__hiddenNote
import tech.ghemotoc.ui.resources.comments__comment__onEarlierVersion
import tech.ghemotoc.ui.resources.comments__comment__onParagraph
import tech.ghemotoc.ui.resources.comments__comment__removed
import tech.ghemotoc.ui.resources.comments__comment__reply
import tech.ghemotoc.ui.resources.comments__comment__reportLabel
import tech.ghemotoc.ui.resources.comments__comment__showSpoiler
import tech.ghemotoc.ui.resources.comments__comment__spoilerNote
import tech.ghemotoc.ui.resources.comments__comment__writer
import tech.ghemotoc.ui.resources.comments__composer__replyLabel
import tech.ghemotoc.ui.resources.comments__downvote__label
import tech.ghemotoc.ui.resources.comments__paragraph__quotedWords
import tech.ghemotoc.ui.resources.comments__section__empty
import tech.ghemotoc.ui.resources.comments__section__newestFirst
import tech.ghemotoc.ui.resources.comments__section__off
import tech.ghemotoc.ui.resources.comments__section__oldestFirst
import tech.ghemotoc.ui.resources.comments__section__order
import tech.ghemotoc.ui.resources.comments__section__showMore
import tech.ghemotoc.ui.resources.reading__reader__endMeta__comments
import tech.ghemotoc.ui.resources.reading__storyPage__reportShort
import tech.ghemotoc.ui.stories.CountLine
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The line with the count and the order stands before the first comment. */
private const val ITEMS_BEFORE_COMMENTS = 1

/** One line of the list. @property isReply it stands under the comment it answers. */
private data class CommentLine(val comment: CommentAnswer, val isReply: Boolean)

/** What this reader can do among the comments. @property isBesideText every row is on the one paragraph the page is about. */
private class CommentAbilities(val isMember: Boolean, val canPost: Boolean, val isBesideText: Boolean = false)

/** The list. @param onReport opens the report form for a comment. */
@Composable
internal fun CommentRows(page: CommentsPage, acting: CommentActing, loader: CommentsLoader, onReport: (ReportedItem) -> Unit) {
    val list = rememberLazyListState()
    val answer = page.answer
    val lines = answer.comments.asLines()
    val abilities = CommentAbilities(page.isMember, canPost = page.isMember && answer.isOpen)
    // Moves to the comment a link names, and to a new one once it is in the list.
    LaunchedEffect(acting.goTo, lines.size) {
        val wanted = acting.goTo ?: return@LaunchedEffect
        val index = lines.indexOfFirst { it.comment.id == wanted }
        if (index < 0) return@LaunchedEffect
        list.scrollToItem(if (index == 0) 0 else index + ITEMS_BEFORE_COMMENTS)
        loader.arrived()
    }
    PageList(list) {
        item(key = "head") { CommentsHead(page, loader) }
        pageRows(lines, key = { it.comment.id }) { line -> CommentView(line, abilities, loader, onReport) }
        if (answer.hasMore) item(key = "more") {
            PageSection {
                ButtonGroup {
                    QuietButton(stringResource(Res.string.comments__section__showMore), loader::showMore, isResting = acting.isSaving)
                }
            }
        }
    }
}

/** The notes on one paragraph, under each other in their window. */
@Composable
internal fun NoteRows(page: CommentsPage, acting: CommentActing, loader: CommentsLoader, onReport: (ReportedItem) -> Unit) {
    val lines = page.answer.comments.asLines()
    val abilities = CommentAbilities(page.isMember, canPost = page.isMember && page.answer.isOpen, isBesideText = true)
    Column {
        lines.forEachIndexed { index, line ->
            key(line.comment.id) {
                CompositionLocalProvider(LocalHasLineUnder provides (index < lines.lastIndex)) {
                    ComesIntoView(isWanted = line.comment.id == acting.goTo, loader::arrived) {
                        CommentView(line, abilities, loader, onReport)
                    }
                }
            }
        }
    }
}

/** Scrolls the window to its content while it [isWanted]: a note the reader just posted. */
@Composable
private fun ComesIntoView(isWanted: Boolean, onArrived: () -> Unit, content: @Composable () -> Unit) {
    val place = remember { BringIntoViewRequester() }
    LaunchedEffect(isWanted) {
        if (!isWanted) return@LaunchedEffect
        place.bringIntoView()
        onArrived()
    }
    Box(Modifier.bringIntoViewRequester(place)) { content() }
}

/** Each comment with its replies after it. */
private fun List<CommentAnswer>.asLines(): List<CommentLine> =
    flatMap { comment -> listOf(CommentLine(comment, false)) + comment.replies.map { CommentLine(it, true) } }

/** "41 comments" with their order, or that there are none. */
@Composable
private fun CommentsHead(page: CommentsPage, loader: CommentsLoader) {
    val answer = page.answer
    val total = answer.total
    PageSection {
        when {
            total > 0 -> CountLine(pluralStringResource(Res.plurals.reading__reader__endMeta__comments, total, total)) {
                if (total > 1) OrderLink(page.order, loader::sort)
            }
            !answer.isOn -> StartMessage(stringResource(Res.string.comments__section__off))
            else -> StartMessage(stringResource(Res.string.comments__section__empty))
        }
    }
}

@Composable
private fun OrderLink(order: CommentOrder, onPick: (CommentOrder) -> Unit) {
    val choices = listOf(
        PickChoice(CommentOrder.Newest, stringResource(Res.string.comments__section__newestFirst)),
        PickChoice(CommentOrder.Oldest, stringResource(Res.string.comments__section__oldestFirst)),
    )
    PickLink(stringResource(Res.string.comments__section__order), choices, order, onPick)
}

/** One comment: who, when, what it is about, the words and what can be done with it. */
@Composable
private fun CommentView(line: CommentLine, abilities: CommentAbilities, loader: CommentsLoader, onReport: (ReportedItem) -> Unit) {
    val comment = line.comment
    val gone = goneWords(comment.state)
    val writer = if (comment.isWriter) stringResource(Res.string.comments__comment__writer) else null
    PostRow(
        metaLine(comment.author.shownName, writer),
        timeAtEnd(comment.createdAt),
        gone,
        Modifier.padding(start = if (line.isReply) GhemotocSpace.quoteIndent else GhemotocSpace.none),
        isRemoved = gone != null,
    ) {
        if (gone != null) return@PostRow
        aboutWords(comment, abilities.isBesideText)?.let { HintLine(it) }
        CommentWords(comment)
        if (comment.state == CommentState.Hidden) HintLine(stringResource(Res.string.comments__comment__hiddenNote))
        CommentActions(line, abilities, loader, onReport)
    }
}

/** "Comment deleted.", or that the moderation team removed it; null while its words are there. */
@Composable
private fun goneWords(state: CommentState): String? = when (state) {
    CommentState.Deleted -> stringResource(Res.string.comments__comment__deleted)
    CommentState.Removed -> stringResource(Res.string.comments__comment__removed)
    CommentState.Live, CommentState.Hidden -> null
}

/** "On paragraph 4 · “the words”", or null for a comment on the whole chapter. Beside the text, only the words. */
@Composable
private fun aboutWords(comment: CommentAnswer, isBesideText: Boolean): String? {
    val place = when (val place = comment.place) {
        is CommentPlace.Paragraph -> stringResource(Res.string.comments__comment__onParagraph, place.number)
        CommentPlace.Earlier -> stringResource(Res.string.comments__comment__onEarlierVersion)
        null -> null
    }
    val quote = comment.quote?.let { stringResource(Res.string.comments__paragraph__quotedWords, keptApart(oneLine(it.text))) }
    return metaLine(place.takeUnless { isBesideText }, quote).takeIf { it.isNotEmpty() }
}

/** The words, or a button first when they give something away. */
@Composable
private fun CommentWords(comment: CommentAnswer) {
    var isShown by rememberSaveable(comment.id) { mutableStateOf(!comment.isSpoiler) }
    if (isShown) {
        PostText(comment.body.orEmpty())
        return
    }
    HintLine(stringResource(Res.string.comments__comment__spoilerNote))
    LinkButton(stringResource(Res.string.comments__comment__showSpoiler), { isShown = true })
}

/** Reply, the reactions, and the dots at the end of the line. Replies answer the comment, never each other. */
@Composable
private fun CommentActions(line: CommentLine, abilities: CommentAbilities, loader: CommentsLoader, onReport: (ReportedItem) -> Unit) {
    val comment = line.comment
    Row(verticalAlignment = Alignment.CenterVertically) {
        if (abilities.canPost && !line.isReply) {
            val spoken = stringResource(Res.string.comments__composer__replyLabel, comment.author.shownName)
            LinkButton(
                stringResource(Res.string.comments__comment__reply),
                { loader.replyTo(comment) },
                Modifier.semantics { contentDescription = spoken },
            )
        }
        CommentReactionRow(comment, abilities.isMember, loader, Modifier.weight(1f))
        CommentMenu(comment, abilities.isMember, loader, onReport)
    }
}

/** View profile, Downvote and Report; on the member's own, Delete. */
@Composable
private fun CommentMenu(comment: CommentAnswer, isMember: Boolean, loader: CommentsLoader, onReport: (ReportedItem) -> Unit) {
    val navigator = LocalAppNavigator.current
    val browser = LocalUriHandler.current
    val name = comment.author.shownName
    val label = stringResource(Res.string.comments__comment__reportLabel, name)
    BarMenu(stringResource(Res.string.appReader__moreForComment, name)) { close ->
        if (!comment.isMine) {
            MenuLine(stringResource(Res.string.appInbox__viewProfile), close) { navigator.open(AppRoute.Writer(comment.author.handle)) }
        }
        if (isMember && !comment.isMine && comment.state == CommentState.Live) {
            val words = if (comment.isDownvotedByMe) Res.string.appForums__takeBackDownvote else Res.string.comments__downvote__label
            MenuLine(stringResource(words), close) { loader.toggleDownvote(comment) }
        }
        if (comment.canDelete) MenuLine(stringResource(Res.string.comments__comment__delete), close) { loader.delete(comment) }
        if (!comment.isMine) MenuLine(stringResource(Res.string.reading__storyPage__reportShort), close) {
            // Without an account, the website's form takes the report (DSA art. 16: anyone can report).
            if (isMember) onReport(ReportedItem(ReportableType.COMMENT, comment.id, label)) else browser.openUri("${GhemotocBrand.siteUrl}/report")
        }
    }
}
