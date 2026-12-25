/*
 * Why a thread, a reply or a vote was refused, in the website's words (S1-E16-24; the website's
 * src/features/forums/lib/failures).
 * Who calls it: NewThreadLoader and ThreadLoader for the reason; their screens for the words.
 * What it calls next: nothing. ForumRulesTest covers forumProblemFor().
 */
package tech.ghemotoc.ui.forums

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.forums__failures__body__empty
import tech.ghemotoc.ui.resources.forums__failures__body__html
import tech.ghemotoc.ui.resources.forums__failures__body__link
import tech.ghemotoc.ui.resources.forums__failures__body__too_long
import tech.ghemotoc.ui.resources.forums__failures__body__too_many_words
import tech.ghemotoc.ui.resources.forums__failures__category
import tech.ghemotoc.ui.resources.forums__failures__gone
import tech.ghemotoc.ui.resources.forums__failures__locked
import tech.ghemotoc.ui.resources.forums__failures__not_active
import tech.ghemotoc.ui.resources.forums__failures__quote_missing
import tech.ghemotoc.ui.resources.forums__failures__signed_out
import tech.ghemotoc.ui.resources.forums__failures__space_age
import tech.ghemotoc.ui.resources.forums__failures__space_join
import tech.ghemotoc.ui.resources.forums__failures__space_locked
import tech.ghemotoc.ui.resources.forums__failures__space_pending
import tech.ghemotoc.ui.resources.forums__failures__title__empty
import tech.ghemotoc.ui.resources.forums__failures__title__html
import tech.ghemotoc.ui.resources.forums__failures__title__too_long
import tech.ghemotoc.ui.resources.forums__failures__too_many
import tech.ghemotoc.ui.resources.forums__failures__too_many_unknown
import tech.ghemotoc.ui.resources.forums__failures__unreachable

/** The field a refusal is about; [Form] is about none of them. */
enum class ForumField { Forum, Title, Body, Form }

/**
 * Every refusal the forums know.
 *
 * @property hint the short code the database sends with it, or null for one without.
 */
enum class ForumRefusal(val hint: String?, val field: ForumField, internal val words: StringResource) {
    Category("forum:category", ForumField.Forum, Res.string.forums__failures__category),
    TitleEmpty("title:empty", ForumField.Title, Res.string.forums__failures__title__empty),
    TitleTooLong("title:too_long", ForumField.Title, Res.string.forums__failures__title__too_long),
    TitleHtml("title:html", ForumField.Title, Res.string.forums__failures__title__html),
    BodyEmpty("body:empty", ForumField.Body, Res.string.forums__failures__body__empty),
    BodyTooLong("body:too_long", ForumField.Body, Res.string.forums__failures__body__too_long),
    BodyTooManyWords("body:too_many_words", ForumField.Body, Res.string.forums__failures__body__too_many_words),
    BodyHtml("body:html", ForumField.Body, Res.string.forums__failures__body__html),
    BodyLink("body:link", ForumField.Body, Res.string.forums__failures__body__link),
    QuoteMissing("quote:missing", ForumField.Form, Res.string.forums__failures__quote_missing),
    Locked("thread:locked", ForumField.Form, Res.string.forums__failures__locked),
    SpaceJoin("space:join", ForumField.Form, Res.string.forums__failures__space_join),
    SpacePending("space:pending", ForumField.Form, Res.string.forums__failures__space_pending),
    SpaceAge("space:age", ForumField.Form, Res.string.forums__failures__space_age),
    SpaceLocked("space:locked", ForumField.Form, Res.string.forums__failures__space_locked),
    SignedOut("signed_out", ForumField.Form, Res.string.forums__failures__signed_out),
    NotActive(null, ForumField.Form, Res.string.forums__failures__not_active),
    Gone(null, ForumField.Form, Res.string.forums__failures__gone),
    TooMany(null, ForumField.Form, Res.string.forums__failures__too_many_unknown),
    Unreachable(null, ForumField.Form, Res.string.forums__failures__unreachable),
}

/** A refusal. @property minutes how long to wait, when the database says it. */
data class ForumProblem(val refusal: ForumRefusal, val minutes: Int? = null)

/** What [failure] means. The hint is "wait_minutes:12" for the hourly limit. */
fun forumProblemFor(failure: DataResult.Failure): ForumProblem {
    ForumRefusal.entries.firstOrNull { it.hint != null && it.hint == failure.hint }?.let { return ForumProblem(it) }
    return when (failure.problem) {
        DataProblem.SignedOut -> ForumProblem(ForumRefusal.SignedOut)
        DataProblem.NotAllowed, DataProblem.Paused -> ForumProblem(ForumRefusal.NotActive)
        DataProblem.NotFound -> ForumProblem(ForumRefusal.Gone)
        DataProblem.TooMany -> ForumProblem(ForumRefusal.TooMany, waitMinutes(failure.hint))
        else -> ForumProblem(ForumRefusal.Unreachable)
    }
}

/** The minutes in "wait_minutes:12", or null. */
internal fun waitMinutes(hint: String?): Int? = hint?.substringAfter("wait_minutes:", "")?.toIntOrNull()

/** The problem in words. */
@Composable
internal fun forumProblemWords(problem: ForumProblem): String {
    val minutes = problem.minutes ?: return stringResource(problem.refusal.words)
    return pluralStringResource(Res.plurals.forums__failures__too_many, minutes, minutes)
}
