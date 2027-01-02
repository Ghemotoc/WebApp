/*
 * Comments on the chapters: every comment readers wrote under the member's own chapters, newest
 * first, with "Reply" to that chapter's comments, where report and block are (S1-E16-102; the
 * website's /write/comments, GAPS-5).
 * Who calls it: RouteScreen for AppRoute.ReaderComments, from Write.
 * What it calls next: ReaderCommentsViewModel; the writer's page and the chapter's comments.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ReaderComment
import tech.ghemotoc.data.ReaderCommentsPage
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.forums.PostText
import tech.ghemotoc.ui.library.RefreshOnReturn
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.stories.timeAgo
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.resources.writing__allComments__everyStory
import tech.ghemotoc.ui.resources.writing__allComments__heading
import tech.ghemotoc.ui.resources.writing__allComments__lead
import tech.ghemotoc.ui.resources.writing__allComments__loadFailed
import tech.ghemotoc.ui.resources.writing__allComments__showOlder
import tech.ghemotoc.ui.resources.writing__allComments__storyLabel
import tech.ghemotoc.ui.resources.yourWriting__dashboard__comments__empty
import tech.ghemotoc.ui.resources.yourWriting__dashboard__comments__onChapterOf
import tech.ghemotoc.ui.resources.yourWriting__dashboard__comments__reply
import tech.ghemotoc.ui.resources.yourWriting__dashboard__comments__replyLabel

/** The page. @param modifier size and padding from the frame. */
@Composable
fun ReaderCommentsScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "reader-comments") { ReaderCommentsViewModel(backend) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    // A reply or a block made on the chapter's page shows on the way back.
    RefreshOnReturn(model.loader)
    val name = stringResource(Res.string.writing__allComments__heading)
    ListPage(modifier, bar = { ScreenTopBar(name) }) {
        ListPageState(
            state,
            name,
            model.loader::tryAgain,
            loading = { RowsSkeleton() },
            signedOut = { StartPage { StartMessage(stringResource(Res.string.writing__allComments__lead)) { JoinOrLogIn() } } },
        ) { CommentsList(it, model) }
    }
}

/** The story picker, the comments and "Show older". */
@Composable
private fun CommentsList(page: ReaderCommentsPage, model: ReaderCommentsViewModel) {
    val story by model.story.collectAsStateWithLifecycle()
    val older by model.older.collectAsStateWithLifecycle()
    PageList {
        item(key = "lead") { PageSection(top = GhemotocSpace.small) { PageText(stringResource(Res.string.writing__allComments__lead)) } }
        // With one story there is nothing to pick between.
        if (page.stories.size > 1) {
            item(key = "story") { PageSection { StoryPick(page, story.slug, model::pickStory) } }
        }
        if (page.comments.isEmpty()) {
            item(key = "empty") { PageSection(top = GhemotocSpace.huge) { PageText(stringResource(Res.string.yourWriting__dashboard__comments__empty)) } }
        }
        page.comments.forEach { comment ->
            item(key = comment.id) { PageSection { CommentCard(comment) } }
        }
        if (page.hasMore) {
            item(key = "older") { PageSection { OlderButton(older, model::showOlder) } }
        }
    }
}

/** "Story": every story or one of them. */
@Composable
private fun StoryPick(page: ReaderCommentsPage, picked: String?, onPick: (String?) -> Unit) {
    val everyStory = PickChoice<String?>(null, stringResource(Res.string.writing__allComments__everyStory))
    val choices = listOf(everyStory) + page.stories.map { PickChoice<String?>(it.slug, it.title) }
    SettingsGroup {
        row { PickRow(stringResource(Res.string.writing__allComments__storyLabel), choices, picked, onPick) }
    }
}

/** One comment: who and where, the words, and the way to answer. */
@Composable
private fun CommentCard(comment: ReaderComment) {
    val navigator = LocalAppNavigator.current
    val number = comment.chapterPosition.toString()
    val where = stringResource(
        Res.string.yourWriting__dashboard__comments__onChapterOf,
        number,
        comment.storyTitle,
        timeAgo(comment.createdAt).orEmpty(),
    )
    val replyLabel = stringResource(Res.string.yourWriting__dashboard__comments__replyLabel, comment.displayName, number)
    Column {
        // No line here: it would part the person from their words.
        LastRow { PersonRow(comment.displayName, comment.handle, where, onOpen = { navigator.open(AppRoute.Writer(comment.handle)) }) }
        PostText(if (comment.isShortened) comment.body + "…" else comment.body)
        LinkButton(
            stringResource(Res.string.yourWriting__dashboard__comments__reply),
            onClick = { navigator.open(AppRoute.ChapterComments(comment.storySlug, comment.chapterCode, comment.id)) },
            modifier = Modifier.semantics { contentDescription = replyLabel },
        )
    }
}

/** "Show older", and what to say when that page didn't come. */
@Composable
private fun OlderButton(older: OlderComments, onShowOlder: () -> Unit) {
    Column {
        if (older == OlderComments.Failed) ProblemLine(stringResource(Res.string.writing__allComments__loadFailed))
        QuietButton(stringResource(Res.string.writing__allComments__showOlder), onShowOlder, isResting = older == OlderComments.Loading)
    }
}
