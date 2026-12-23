/*
 * Why joining or leaving a space was refused, in the reader's words (S1-E16-24; the website's
 * src/features/spaces/lib/spaceFailures.ts).
 * Who calls it: SpaceLoader makes them, SpaceScreen shows them.
 * What it calls next: nothing. SpaceRulesTest covers spaceProblemFor().
 */
package tech.ghemotoc.ui.spaces

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.forums.waitMinutes
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.spaces__failures__age
import tech.ghemotoc.ui.resources.spaces__failures__age_unknown
import tech.ghemotoc.ui.resources.spaces__failures__blocked
import tech.ghemotoc.ui.resources.spaces__failures__class_only
import tech.ghemotoc.ui.resources.spaces__failures__missing
import tech.ghemotoc.ui.resources.spaces__failures__not_active
import tech.ghemotoc.ui.resources.spaces__failures__owner_leaving
import tech.ghemotoc.ui.resources.spaces__failures__signed_out
import tech.ghemotoc.ui.resources.spaces__failures__too_many
import tech.ghemotoc.ui.resources.spaces__failures__too_many_unknown
import tech.ghemotoc.ui.resources.spaces__failures__unreachable

/** Every refusal of joining and leaving. @property hint the short code the database sends with it, or null. */
enum class SpaceRefusal(val hint: String?, internal val words: StringResource) {
    SignedOut("signed_out", Res.string.spaces__failures__signed_out),
    AgeUnknown("space:age_unknown", Res.string.spaces__failures__age_unknown),
    Age("space:age", Res.string.spaces__failures__age),
    Blocked("space:blocked", Res.string.spaces__failures__blocked),
    ClassOnly("space:class", Res.string.spaces__failures__class_only),
    Owner("space:owner", Res.string.spaces__failures__owner_leaving),
    NotActive(null, Res.string.spaces__failures__not_active),
    Missing("space:missing", Res.string.spaces__failures__missing),
    TooMany(null, Res.string.spaces__failures__too_many_unknown),
    Unreachable(null, Res.string.spaces__failures__unreachable),
}

/** A refusal. @property minutes how long to wait, when the database says it. */
data class SpaceProblem(val refusal: SpaceRefusal, val minutes: Int? = null)

/** What [failure] means. */
fun spaceProblemFor(failure: DataResult.Failure): SpaceProblem {
    SpaceRefusal.entries.firstOrNull { it.hint != null && it.hint == failure.hint }?.let { return SpaceProblem(it) }
    return when (failure.problem) {
        DataProblem.SignedOut -> SpaceProblem(SpaceRefusal.SignedOut)
        DataProblem.NotAllowed, DataProblem.Paused -> SpaceProblem(SpaceRefusal.NotActive)
        DataProblem.NotFound -> SpaceProblem(SpaceRefusal.Missing)
        DataProblem.TooMany -> SpaceProblem(SpaceRefusal.TooMany, waitMinutes(failure.hint))
        else -> SpaceProblem(SpaceRefusal.Unreachable)
    }
}

/** The problem in words. */
@Composable
internal fun spaceProblemWords(problem: SpaceProblem): String {
    val minutes = problem.minutes ?: return stringResource(problem.refusal.words)
    return pluralStringResource(Res.plurals.spaces__failures__too_many, minutes, minutes)
}
