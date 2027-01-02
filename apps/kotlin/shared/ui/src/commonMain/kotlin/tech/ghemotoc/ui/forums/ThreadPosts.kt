/*
 * A thread's title and its posts (S1-E16-24; boards F05 and F05f).
 * Who calls it: ThreadScreen.
 * What it calls next: PostRow and PostText for each post, ThreadLoader for a vote or a quote, the
 * writer's page.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import kotlin.time.Instant
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PostRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.rememberCopyText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__copyLink
import tech.ghemotoc.ui.resources.appForums__lockedOn
import tech.ghemotoc.ui.resources.appForums__morePost
import tech.ghemotoc.ui.resources.appForums__reply
import tech.ghemotoc.ui.resources.appForums__replyTo
import tech.ghemotoc.ui.resources.appForums__reportPost
import tech.ghemotoc.ui.resources.appForums__saidLine
import tech.ghemotoc.ui.resources.appForums__takeBackDownvote
import tech.ghemotoc.ui.resources.appForums__takeBackUpvote
import tech.ghemotoc.ui.resources.appInbox__viewProfile
import tech.ghemotoc.ui.resources.forums__answer__mark
import tech.ghemotoc.ui.resources.forums__answer__pill
import tech.ghemotoc.ui.resources.forums__answer__unmark
import tech.ghemotoc.ui.resources.forums__list__replies
import tech.ghemotoc.ui.resources.forums__locked__byTeam
import tech.ghemotoc.ui.resources.forums__locked__goTo
import tech.ghemotoc.ui.resources.forums__locked__heading
import tech.ghemotoc.ui.resources.forums__locked__stillRead
import tech.ghemotoc.ui.resources.forums__person__deleted
import tech.ghemotoc.ui.resources.forums__post__delete
import tech.ghemotoc.ui.resources.forums__post__deleted
import tech.ghemotoc.ui.resources.forums__post__edit
import tech.ghemotoc.ui.resources.forums__post__edited
import tech.ghemotoc.ui.resources.forums__post__hiddenBySpaceNote
import tech.ghemotoc.ui.resources.forums__post__hiddenNote
import tech.ghemotoc.ui.resources.forums__post__quote
import tech.ghemotoc.ui.resources.forums__post__removed
import tech.ghemotoc.ui.resources.forums__post__reportLabel
import tech.ghemotoc.ui.resources.forums__quote__deleted
import tech.ghemotoc.ui.resources.forums__quote__removed
import tech.ghemotoc.ui.resources.forums__quote__unavailable
import tech.ghemotoc.ui.resources.forums__thread__hiddenNote
import tech.ghemotoc.ui.resources.forums__thread__membersOnlyBody
import tech.ghemotoc.ui.resources.forums__thread__membersOnlyTitle
import tech.ghemotoc.ui.resources.forums__thread__newSince
import tech.ghemotoc.ui.resources.forums__thread__showMore
import tech.ghemotoc.ui.resources.forums__votes__count
import tech.ghemotoc.ui.resources.forums__votes__downvote
import tech.ghemotoc.ui.resources.forums__votes__upvoteLabel
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAgo
import tech.ghemotoc.ui.stories.timeAtEnd
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What stands above the first post: the title, and the lock where there is one. */
private const val ITEMS_BEFORE_POSTS = 1

/** The list. @param open shows a window over the thread. */
@Composable
internal fun ThreadPosts(page: ThreadPage, acting: ThreadActing, loader: ThreadLoader, open: (ThreadWindow) -> Unit) {
    val list = rememberLazyListState()
    val posts = page.answer.posts
    // Opens at the first new post, and moves to a reply once it is in the list.
    LaunchedEffect(acting.goTo, posts.size) {
        val index = posts.indexOfFirst { it.number >= (acting.goTo ?: return@LaunchedEffect) }
        if (index < 0) return@LaunchedEffect
        list.scrollToItem(if (index == 0) 0 else index + ITEMS_BEFORE_POSTS)
        loader.arrived()
    }
    PageList(list) {
        item(key = "head") { ThreadHead(page) }
        pageRows(posts, key = { it.id }) { post ->
            Column {
                if (post.number == page.firstNew && post != posts.first()) {
                    CenteredHint(stringResource(Res.string.forums__thread__newSince), Modifier.padding(top = GhemotocSpace.medium))
                }
                PostView(post, page, loader, open)
            }
        }
        if (page.answer.hasMore) item(key = "more") {
            PageSection {
                ButtonGroup {
                    QuietButton(stringResource(Res.string.forums__thread__showMore), loader::showMore, isResting = acting.isSaving)
                }
            }
        }
        if (page.answer.moreForMembers) item(key = "members") {
            PageSection(top = GhemotocSpace.section) {
                StartMessage(
                    stringResource(Res.string.forums__thread__membersOnlyTitle),
                    stringResource(Res.string.forums__thread__membersOnlyBody),
                ) { JoinOrLogIn() }
            }
        }
    }
}

/** The title, who started it and how many answered, and why nobody can reply. */
@Composable
private fun ThreadHead(page: ThreadPage) {
    val thread = page.thread
    PageSection {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
            Text(
                thread.title,
                Modifier.fillMaxWidth().semantics { heading() },
                style = GhemotocText.titleMessage.centered(),
                color = GhemotocTokens.colors.heading,
            )
            CenteredHint(metaLine(personName(thread.author), repliesText(thread.replyCount)))
            if (thread.state == HIDDEN) CenteredHint(stringResource(Res.string.forums__thread__hiddenNote))
            thread.lock?.let { LockBox(it) }
        }
    }
}

/** Since when and why the thread is locked, and where it goes on (board F05f). */
@Composable
private fun LockBox(lock: ThreadLock) {
    val navigator = LocalAppNavigator.current
    val day = lock.lockedAt?.let { Instant.parseOrNull(it) }?.let { longDate(it) }
    ContentCard(Modifier.padding(top = GhemotocSpace.small)) {
        StartMessage(stringResource(Res.string.forums__locked__heading)) {
            if (day != null) {
                val why = lock.reason?.let { stringResource(Res.string.forums__locked__byTeam, day, it) }
                WindowText(why ?: stringResource(Res.string.appForums__lockedOn, day))
            }
            WindowText(stringResource(Res.string.forums__locked__stillRead))
            lock.next?.let { next ->
                val words = stringResource(Res.string.forums__locked__goTo, next.title)
                LinkButton(words, { navigator.open(AppRoute.Thread(next.number)) }, isCentered = true)
            }
        }
    }
}

/** One post: who, when, what it quotes, the words and what can be done with it. */
@Composable
private fun PostView(post: PostAnswer, page: ThreadPage, loader: ThreadLoader, open: (ThreadWindow) -> Unit) {
    val name = personName(post.author)
    val gone = goneWords(post.state)
    val hasActions = gone == null && page.thread.lock == null && (page.thread.canReply || post.votes != null)
    val menu: (@Composable () -> Unit)? = if (gone == null) ({ PostMenu(post, name, page, loader, open) }) else null
    PostRow(name, timeAtEnd(post.createdAt), gone, isRemoved = gone != null, after = menu.takeUnless { hasActions }) {
        if (gone == null) {
            post.quotes.forEach { QuoteBox(it) }
            PostText(post.body.orEmpty())
            postNote(post)?.let { HintLine(it) }
        }
        if (hasActions) PostActions(post, name, page.thread.canReply, loader) { menu?.invoke() }
    }
}

/** "Post deleted", or that the moderation team removed it; null while its words are there. */
@Composable
internal fun goneWords(state: String): String? = when (state) {
    DELETED -> stringResource(Res.string.forums__post__deleted)
    REMOVED -> stringResource(Res.string.forums__post__removed)
    else -> null
}

/** "Answer · Edited 2 days ago", and who sees a hidden post. */
@Composable
private fun postNote(post: PostAnswer): String? {
    val hidden = when {
        post.state != HIDDEN -> null
        post.hiddenBy == "space" -> stringResource(Res.string.forums__post__hiddenBySpaceNote)
        else -> stringResource(Res.string.forums__post__hiddenNote)
    }
    val answer = if (post.isAnswer) stringResource(Res.string.forums__answer__pill) else null
    val edited = timeAgo(post.editedAt)?.let { stringResource(Res.string.forums__post__edited, it) }
    return metaLine(answer, edited, hidden).takeIf { it.isNotEmpty() }
}

/** What the post answers, in a box of its own. A blocked person's words never come with it. */
@Composable
private fun QuoteBox(quote: QuoteAnswer) {
    val words = when (quote.state) {
        "live" -> stringResource(Res.string.appForums__saidLine, personName(quote.author), plainWords(quote.body.orEmpty()))
        DELETED -> stringResource(Res.string.forums__quote__deleted)
        REMOVED -> stringResource(Res.string.forums__quote__removed)
        else -> stringResource(Res.string.forums__quote__unavailable)
    }
    val colors = GhemotocTokens.colors
    Text(
        words,
        Modifier
            .fillMaxWidth()
            .background(colors.surfaceBox, RoundedCornerShape(GhemotocRadii.field))
            .padding(horizontal = GhemotocSpace.medium, vertical = GhemotocSpace.small),
        style = GhemotocText.meta,
        color = colors.meta,
        maxLines = QUOTE_LINES,
        overflow = TextOverflow.Ellipsis,
    )
}

/** A quote shows its start; screen readers read the whole of it. */
private const val QUOTE_LINES = 4

/** Reply, the upvotes and the dots. */
@Composable
private fun PostActions(post: PostAnswer, name: String, canReply: Boolean, loader: ThreadLoader, menu: @Composable () -> Unit) {
    val spokenReply = stringResource(Res.string.appForums__replyTo, name, post.number)
    Row(verticalAlignment = Alignment.CenterVertically) {
        if (canReply) {
            LinkButton(
                stringResource(Res.string.appForums__reply),
                { loader.quote(post, name) },
                Modifier.semantics { contentDescription = spokenReply },
            )
        }
        Spacer(Modifier.weight(1f))
        post.votes?.let { votes -> UpvoteButton(votes, post.number) { loader.vote(post, VOTE_UP) } }
        menu()
    }
}

/** The arrow with its count; the whole of it is the button. The writer of the post only sees the count. */
@Composable
private fun UpvoteButton(votes: VotesAnswer, number: Int, onPress: () -> Unit) {
    val isMine = votes.mine == VOTE_UP
    val spoken = when {
        !votes.canVote -> pluralStringResource(Res.plurals.forums__votes__count, votes.up, votes.up)
        isMine -> pluralStringResource(Res.plurals.appForums__takeBackUpvote, votes.up, votes.up, number)
        else -> pluralStringResource(Res.plurals.forums__votes__upvoteLabel, votes.up, votes.up, number)
    }
    val color = if (isMine) GhemotocTokens.colors.link else GhemotocTokens.colors.meta
    Row(
        Modifier
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .then(if (votes.canVote) Modifier.toggleable(isMine, role = Role.Button, onValueChange = { onPress() }) else Modifier)
            .semantics { contentDescription = spoken }
            .heightIn(min = GhemotocSize.touch)
            .widthIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        // The arrow of the icon set, turned up.
        AppIcon(GhemotocIcons.ArrowRight, spokenName = null, Modifier.rotate(-90f), tint = color)
        // Bold as well as colored, so that color is never the only sign (WCAG 1.4.1).
        val style = if (isMine) GhemotocText.buttonSmall else GhemotocText.meta
        Text(votes.up.toString(), Modifier.clearAndSetSemantics { }, style = style, color = color)
    }
}

/** Quote, Downvote, Copy link and Report post; on the member's own, Edit, Copy link and Delete (F05c). */
@Composable
private fun PostMenu(post: PostAnswer, name: String, page: ThreadPage, loader: ThreadLoader, open: (ThreadWindow) -> Unit) {
    val navigator = LocalAppNavigator.current
    val copy = rememberCopyText()
    val label = stringResource(Res.string.forums__post__reportLabel, post.number, name)
    BarMenu(stringResource(Res.string.appForums__morePost, post.number)) { close ->
        if (post.canMarkAnswer) {
            val words = if (post.isAnswer) Res.string.forums__answer__unmark else Res.string.forums__answer__mark
            MenuLine(stringResource(words), close) { loader.toggleAnswer(post) }
        }
        if (page.thread.canReply) MenuLine(stringResource(Res.string.forums__post__quote), close) { loader.quote(post, name) }
        if (post.canEdit) MenuLine(stringResource(Res.string.forums__post__edit), close) { open(ThreadWindow.Edit(post, page.titleWith(post))) }
        if (post.votes?.canVote == true) {
            val isDown = post.votes.mine == VOTE_DOWN
            val words = if (isDown) Res.string.appForums__takeBackDownvote else Res.string.forums__votes__downvote
            MenuLine(stringResource(words), close) { loader.vote(post, VOTE_DOWN) }
        }
        MenuLine(stringResource(Res.string.appForums__copyLink), close) {
            copy(threadAddress(page.thread, post.number))
            loader.linkCopied()
        }
        post.author?.takeUnless { post.isMine }?.let { writer ->
            MenuLine(stringResource(Res.string.appInbox__viewProfile), close) { navigator.open(AppRoute.Writer(writer.handle)) }
        }
        if (post.canDelete) MenuLine(stringResource(Res.string.forums__post__delete), close) { open(ThreadWindow.Delete(post)) }
        if (!post.isMine) MenuLine(stringResource(Res.string.appForums__reportPost), close) {
            open(ThreadWindow.Report(ReportedItem(ReportableType.FORUM_POST, post.id, label)))
        }
    }
}

/** A person's name, or that the account is closed. */
@Composable
internal fun personName(person: ForumPerson?): String = person?.shownName ?: stringResource(Res.string.forums__person__deleted)

/** "14 replies". */
@Composable
internal fun repliesText(count: Int): String = pluralStringResource(Res.plurals.forums__list__replies, count, count)
