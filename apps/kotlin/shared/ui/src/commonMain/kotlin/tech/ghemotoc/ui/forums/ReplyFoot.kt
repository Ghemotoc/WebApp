/*
 * What stands at the foot of a thread: the reply field, or why this reader can't reply (S1-E16-24;
 * boards F05 and F05e).
 * Who calls it: ThreadScreen.
 * What it calls next: ThreadLoader; the space's page or Log in.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextOverflow
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainIconButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appForums__joinToReply
import tech.ghemotoc.ui.resources.appForums__otherAgeGroup
import tech.ghemotoc.ui.resources.appForums__quoting
import tech.ghemotoc.ui.resources.appForums__removeQuote
import tech.ghemotoc.ui.resources.appForums__sendReply
import tech.ghemotoc.ui.resources.forums__failures__space_locked
import tech.ghemotoc.ui.resources.forums__failures__space_pending
import tech.ghemotoc.ui.resources.forums__reply__heading
import tech.ghemotoc.ui.resources.forums__reply__logIn
import tech.ghemotoc.ui.resources.forums__reply__missing
import tech.ghemotoc.ui.resources.forums__reply__notActive
import tech.ghemotoc.ui.search.CrossIcon
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How far the field grows before the text scrolls inside it. */
private const val MOST_LINES = 5

/** False for a locked thread, which says so at its top, and for the visitor's box in the list. */
internal val ThreadPage.hasFoot: Boolean get() = thread.lock == null && !answer.moreForMembers

/** The foot. */
@Composable
internal fun ReplyFoot(page: ThreadPage, acting: ThreadActing, loader: ThreadLoader) = BottomBar {
    val navigator = LocalAppNavigator.current
    when {
        page.thread.canReply -> ReplyField(acting, loader)
        !page.isMember -> LinkButton(stringResource(Res.string.forums__reply__logIn), { navigator.open(AppRoute.LogIn) })
        else -> CannotReply(page.stop ?: ReplyStop.NotActive, page.thread.space)
    }
}

/** The post it answers, the field and Send, with what went wrong above them. */
@Composable
private fun ReplyField(acting: ThreadActing, loader: ThreadLoader) {
    val problem = acting.problem?.let {
        // An empty reply has its own words; the rest are the same for every post.
        if (it.refusal == ForumRefusal.BodyEmpty) stringResource(Res.string.forums__reply__missing) else forumProblemWords(it)
    }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        acting.quote?.let { QuoteLine(it, onRemove = { loader.quote(null) }) }
        if (problem != null) ProblemLine(problem)
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.Bottom) {
            FieldBox(
                acting.text,
                loader::type,
                spokenName = stringResource(Res.string.forums__reply__heading),
                modifier = Modifier.weight(1f),
                typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
                problem = problem,
                placeholder = stringResource(Res.string.forums__reply__heading),
                maxLines = MOST_LINES,
                isLocked = acting.isSaving,
            )
            MainIconButton(GhemotocIcons.Send, stringResource(Res.string.appForums__sendReply), loader::send, isResting = acting.isSaving)
        }
    }
}

/** "Quoting mara: “…”" with a cross that takes it off. */
@Composable
private fun QuoteLine(quote: QuotedPost, onRemove: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            stringResource(Res.string.appForums__quoting, quote.name, quote.words),
            Modifier.weight(1f).semantics { liveRegion = LiveRegionMode.Polite },
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
        )
        IconButtonBox(onRemove) { CrossIcon(stringResource(Res.string.appForums__removeQuote)) }
    }
}

/** Why a member can't reply, with the way in where there is one. */
@Composable
private fun CannotReply(stop: ReplyStop, space: ThreadSpace?) {
    val navigator = LocalAppNavigator.current
    val name = space?.name.orEmpty()
    if (stop == ReplyStop.JoinSpace && space != null) {
        LinkButton(stringResource(Res.string.appForums__joinToReply, name), { navigator.open(AppRoute.Space(space.slug)) })
        return
    }
    val words = when (stop) {
        ReplyStop.Waiting -> stringResource(Res.string.forums__failures__space_pending)
        ReplyStop.OtherAgeGroup -> stringResource(Res.string.appForums__otherAgeGroup, name)
        ReplyStop.SpaceLocked -> stringResource(Res.string.forums__failures__space_locked)
        else -> stringResource(Res.string.forums__reply__notActive)
    }
    CenteredHint(words, Modifier.padding(vertical = GhemotocSpace.small))
}
