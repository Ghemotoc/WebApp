/*
 * What stands at the foot of a chapter's comments: the field, or why this reader can't comment
 * (S1-E16-36; board X13).
 * Who calls it: CommentsScreen, and NotesWindow for the notes on a paragraph.
 * What it calls next: CommentsLoader; Log in.
 */
package tech.ghemotoc.ui.comments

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
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextOverflow
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BottomBar
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainIconButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TickRow
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.notes.oneLine
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.comments__composer__cancel
import tech.ghemotoc.ui.resources.comments__composer__counter
import tech.ghemotoc.ui.resources.comments__composer__counterLabel
import tech.ghemotoc.ui.resources.comments__composer__label
import tech.ghemotoc.ui.resources.comments__composer__paragraphLabel
import tech.ghemotoc.ui.resources.comments__composer__post
import tech.ghemotoc.ui.resources.comments__composer__postNote
import tech.ghemotoc.ui.resources.comments__composer__postReply
import tech.ghemotoc.ui.resources.comments__composer__replyLabel
import tech.ghemotoc.ui.resources.comments__composer__spoiler
import tech.ghemotoc.ui.resources.comments__failures__paused_unknown
import tech.ghemotoc.ui.resources.comments__part__addNoteOnWords
import tech.ghemotoc.ui.resources.comments__part__commentingOn
import tech.ghemotoc.ui.resources.comments__part__wholeParagraph
import tech.ghemotoc.ui.resources.comments__section__followersOnly
import tech.ghemotoc.ui.resources.comments__section__logIn
import tech.ghemotoc.ui.resources.comments__section__off
import tech.ghemotoc.ui.resources.comments__section__paused
import tech.ghemotoc.ui.resources.comments__section__resumeNow
import tech.ghemotoc.ui.search.CrossIcon
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.write.momentText

/** How far the field grows before the text scrolls inside it. */
private const val MOST_LINES = 5

/** From this share of the limit on, the count of characters shows. */
private const val COUNT_FROM = 0.8

/** True while this story takes comments from this reader. */
internal val CommentsAnswer.isOpen: Boolean get() = isOn && pausedUntil == null && mayComment

/** The foot. */
@Composable
internal fun CommentFoot(page: CommentsPage, acting: CommentActing, loader: CommentsLoader) {
    val answer = page.answer
    // An empty page already says that comments are off.
    if (!answer.isOn && answer.total == 0) return
    BottomBar { FieldOrReason(page, acting, loader) }
}

/** The field, or why there is none. */
@Composable
internal fun FieldOrReason(page: CommentsPage, acting: CommentActing, loader: CommentsLoader) {
    val answer = page.answer
    val navigator = LocalAppNavigator.current
    when {
        !answer.isOn -> WhyNot(stringResource(Res.string.comments__section__off))
        answer.pausedUntil != null -> PausedLine(answer.pausedUntil, answer.canResume, acting.isSaving, loader::resume)
        !page.isMember -> LinkButton(stringResource(Res.string.comments__section__logIn), { navigator.open(AppRoute.LogIn) })
        !answer.mayComment -> WhyNot(stringResource(Res.string.comments__section__followersOnly))
        else -> CommentField(acting, loader)
    }
}

@Composable
private fun WhyNot(words: String) = CenteredHint(words, Modifier.padding(vertical = GhemotocSpace.small))

/** Until when comments are paused; their writer can open them now. */
@Composable
private fun PausedLine(until: String, canResume: Boolean, isResting: Boolean, onResume: () -> Unit) {
    val opens = openingTime(until)
    val words = if (opens == null) {
        stringResource(Res.string.comments__failures__paused_unknown)
    } else {
        stringResource(Res.string.comments__section__paused, opens)
    }
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        WhyNot(words)
        if (canResume) LinkButton(stringResource(Res.string.comments__section__resumeNow), onResume, isResting = isResting)
    }
}

/** "11 December 2026, 18:00", or null for a moment that can't be read. */
@Composable
internal fun openingTime(until: String?): String? = until?.let { Instant.parseOrNull(it) }?.let { momentText(it) }

/** Who the text answers, the field and Send, what went wrong above them and the spoiler box under them. */
@Composable
private fun CommentField(acting: CommentActing, loader: CommentsLoader) {
    val replyTo = acting.replyTo
    val problem = acting.problem?.let { commentProblemWords(it, acting.limit) }
    val words = acting.words.takeIf { replyTo == null }
    val name = when {
        words != null -> stringResource(Res.string.comments__part__addNoteOnWords, acting.limit)
        acting.isNote -> stringResource(Res.string.comments__composer__paragraphLabel, acting.limit)
        else -> stringResource(Res.string.comments__composer__label)
    }
    val send = when {
        replyTo != null -> Res.string.comments__composer__postReply
        acting.isNote -> Res.string.comments__composer__postNote
        else -> Res.string.comments__composer__post
    }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (replyTo != null) {
            val line = stringResource(Res.string.comments__composer__replyLabel, replyTo.author.shownName)
            AboutLine(line, stringResource(Res.string.comments__composer__cancel), onRemove = { loader.replyTo(null) })
        }
        if (words != null) {
            val line = stringResource(Res.string.comments__part__commentingOn, oneLine(words.text))
            AboutLine(line, stringResource(Res.string.comments__part__wholeParagraph), onRemove = { loader.choose(null) })
        }
        if (problem != null) ProblemLine(problem)
        Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small), verticalAlignment = Alignment.Bottom) {
            FieldBox(
                acting.text,
                loader::type,
                spokenName = name,
                modifier = Modifier.weight(1f),
                typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
                problem = problem,
                placeholder = name,
                maxLines = MOST_LINES,
                isLocked = acting.isSaving,
            )
            MainIconButton(GhemotocIcons.Send, stringResource(send), loader::send, isResting = acting.isSaving)
        }
        // The box comes with the first letter, so an empty field stays one line high.
        if (acting.text.isNotEmpty()) SpoilerAndCount(acting, loader)
    }
}

/** "Hide as a spoiler", and "2,850 / 3,000" when the limit is near. */
@Composable
private fun SpoilerAndCount(acting: CommentActing, loader: CommentsLoader) {
    TickRow(
        AnnotatedString(stringResource(Res.string.comments__composer__spoiler)),
        acting.isSpoiler,
        loader::markSpoiler,
        GhemotocText.body.copy(color = GhemotocTokens.colors.body),
    )
    val count = acting.text.length
    if (count < acting.limit * COUNT_FROM) return
    val spoken = stringResource(Res.string.comments__composer__counterLabel, count, acting.limit)
    Text(
        stringResource(Res.string.comments__composer__counter, count, acting.limit),
        Modifier.semantics { contentDescription = spoken },
        style = GhemotocText.meta,
        color = GhemotocTokens.colors.meta,
    )
}

/** "Reply to mara", or the words the note is on, with a cross that takes it off. @param removeName what the cross does. */
@Composable
private fun AboutLine(line: String, removeName: String, onRemove: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            line,
            Modifier.weight(1f).semantics { liveRegion = LiveRegionMode.Polite },
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.meta,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
        )
        IconButtonBox(onRemove) { CrossIcon(removeName) }
    }
}
