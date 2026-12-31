/*
 * Why a comment, a reaction or a downvote was refused, in the website's words (S1-E16-36; the
 * website's commentErrorFrom()).
 * Who calls it: CommentsLoader for the reason; the comments' screen for the words.
 * What it calls next: nothing. CommentsLoaderTest covers commentProblemFor().
 */
package tech.ghemotoc.ui.comments

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.forums.waitMinutes
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.comments__composer__missing
import tech.ghemotoc.ui.resources.comments__failures__comments_off
import tech.ghemotoc.ui.resources.comments__failures__followers_only
import tech.ghemotoc.ui.resources.comments__failures__gone
import tech.ghemotoc.ui.resources.comments__failures__paused
import tech.ghemotoc.ui.resources.comments__failures__paused_unknown
import tech.ghemotoc.ui.resources.comments__failures__quote_gone
import tech.ghemotoc.ui.resources.comments__failures__quote_too_long
import tech.ghemotoc.ui.resources.comments__failures__read_only
import tech.ghemotoc.ui.resources.comments__failures__refused
import tech.ghemotoc.ui.resources.comments__failures__too_long
import tech.ghemotoc.ui.resources.comments__failures__too_many
import tech.ghemotoc.ui.resources.comments__failures__too_many_links
import tech.ghemotoc.ui.resources.comments__failures__too_many_unknown
import tech.ghemotoc.ui.resources.comments__failures__unreachable

/** What stands in front of the moment new comments open again. */
private const val PAUSED_UNTIL = "paused_until:"

/** Why a comment didn't go out. */
sealed interface CommentProblem {
    /** Nothing was typed. */
    data object Empty : CommentProblem

    /** This account can't comment yet. */
    data object ReadOnly : CommentProblem

    /** Only the writer's followers can comment. */
    data object FollowersOnly : CommentProblem

    /** The hourly limit. @property minutes to wait, or null when the database didn't say. */
    data class TooMany(val minutes: Int?) : CommentProblem

    /** A new account's second link in one comment. */
    data object TooManyLinks : CommentProblem

    /** Too long for a paragraph's comments. */
    data object TooLong : CommentProblem

    /** The note is on more words than a note may be on. */
    data object QuoteTooLong : CommentProblem

    /** The writer changed the words the note is on. */
    data object QuoteGone : CommentProblem

    /** The writer turned comments off. */
    data object Off : CommentProblem

    /** The writer paused new comments. @property until when they open again, or null. */
    data class Paused(val until: String?) : CommentProblem

    /** Empty, too long or with HTML in it. */
    data object Refused : CommentProblem

    /** The comment isn't there any more. */
    data object Gone : CommentProblem

    /** No answer. */
    data object Unreachable : CommentProblem
}

/** What [failure] means. */
fun commentProblemFor(failure: DataResult.Failure): CommentProblem = when (failure.problem) {
    DataProblem.NotAllowed, DataProblem.SignedOut ->
        if (failure.hint == "followers_only") CommentProblem.FollowersOnly else CommentProblem.ReadOnly
    DataProblem.TooMany -> CommentProblem.TooMany(waitMinutes(failure.hint))
    DataProblem.Paused -> pausedOrOff(failure.hint)
    DataProblem.Refused -> when {
        failure.hint == "too_many_links" -> CommentProblem.TooManyLinks
        failure.hint?.startsWith("paragraph_too_long") == true -> CommentProblem.TooLong
        failure.hint == "quote_too_long" -> CommentProblem.QuoteTooLong
        failure.hint == "quote_not_found" -> CommentProblem.QuoteGone
        else -> CommentProblem.Refused
    }
    DataProblem.NotFound -> CommentProblem.Gone
    else -> CommentProblem.Unreachable
}

/** The same code stands for a pause and for comments that are off; the hint tells them apart. */
private fun pausedOrOff(hint: String?): CommentProblem {
    if (hint == null || !hint.startsWith(PAUSED_UNTIL)) return CommentProblem.Off
    return CommentProblem.Paused(hint.removePrefix(PAUSED_UNTIL).ifEmpty { null })
}

/** The problem in words. @param limit the most characters this comment may have. */
@Composable
internal fun commentProblemWords(problem: CommentProblem, limit: Int): String = when (problem) {
    CommentProblem.Empty -> stringResource(Res.string.comments__composer__missing)
    CommentProblem.ReadOnly -> stringResource(Res.string.comments__failures__read_only)
    CommentProblem.FollowersOnly -> stringResource(Res.string.comments__failures__followers_only)
    is CommentProblem.TooMany -> problem.minutes?.let { pluralStringResource(Res.plurals.comments__failures__too_many, it, it) }
        ?: stringResource(Res.string.comments__failures__too_many_unknown)
    CommentProblem.TooManyLinks -> stringResource(Res.string.comments__failures__too_many_links)
    CommentProblem.TooLong -> stringResource(Res.string.comments__failures__too_long, limit)
    CommentProblem.QuoteTooLong -> stringResource(Res.string.comments__failures__quote_too_long)
    CommentProblem.QuoteGone -> stringResource(Res.string.comments__failures__quote_gone)
    CommentProblem.Off -> stringResource(Res.string.comments__failures__comments_off)
    is CommentProblem.Paused -> openingTime(problem.until)?.let { stringResource(Res.string.comments__failures__paused, it) }
        ?: stringResource(Res.string.comments__failures__paused_unknown)
    CommentProblem.Refused -> stringResource(Res.string.comments__failures__refused, limit)
    CommentProblem.Gone -> stringResource(Res.string.comments__failures__gone)
    CommentProblem.Unreachable -> stringResource(Res.string.comments__failures__unreachable)
}
