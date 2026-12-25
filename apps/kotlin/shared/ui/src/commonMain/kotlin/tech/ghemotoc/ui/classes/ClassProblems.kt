/*
 * Why something in a class was refused, in the reader's words (S1-E16-25; the website's lists of
 * failures for class points, contests and shared stories).
 * Who calls it: the class loaders make them, the class screens show them.
 * What it calls next: nothing. ClassRulesTest covers classProblemFor().
 */
package tech.ghemotoc.ui.classes

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.classCompetitions__failures__closed
import tech.ghemotoc.ui.resources.classCompetitions__failures__missing
import tech.ghemotoc.ui.resources.classPoints__failures__archived
import tech.ghemotoc.ui.resources.classPoints__failures__budget
import tech.ghemotoc.ui.resources.classPoints__failures__cap
import tech.ghemotoc.ui.resources.classPoints__failures__not_offered
import tech.ghemotoc.ui.resources.classPoints__failures__not_opened
import tech.ghemotoc.ui.resources.classPoints__failures__not_teacher
import tech.ghemotoc.ui.resources.classPoints__failures__note_html
import tech.ghemotoc.ui.resources.classPoints__failures__note_link
import tech.ghemotoc.ui.resources.classPoints__failures__note_off
import tech.ghemotoc.ui.resources.classPoints__failures__note_too_long
import tech.ghemotoc.ui.resources.classPoints__failures__range
import tech.ghemotoc.ui.resources.spaces__failures__not_active
import tech.ghemotoc.ui.resources.spaces__failures__signed_out
import tech.ghemotoc.ui.resources.spaces__failures__too_many_unknown
import tech.ghemotoc.ui.resources.spaces__failures__unreachable
import tech.ghemotoc.ui.resources.spaces__joinClass__ended
import tech.ghemotoc.ui.resources.spaces__storyClass__failures__missing
import tech.ghemotoc.ui.resources.spaces__storyClass__failures__not_yours

/** Every refusal. @property hint the short code the database sends with it, or null. */
enum class ClassProblem(val hint: String?, internal val words: StringResource) {
    InviteEnded("invite:ended", Res.string.spaces__joinClass__ended),
    ContestClosed("competition:closed", Res.string.classCompetitions__failures__closed),
    ContestMissing("competition:missing", Res.string.classCompetitions__failures__missing),
    StoryMissing("story:missing", Res.string.spaces__storyClass__failures__missing),
    ClassNotYours("class:not_yours", Res.string.spaces__storyClass__failures__not_yours),
    PointsNotOffered("points:not_offered", Res.string.classPoints__failures__not_offered),
    PointsNotOpened("points:not_opened", Res.string.classPoints__failures__not_opened),
    PointsCap("points:cap", Res.string.classPoints__failures__cap),
    PointsBudget("points:budget", Res.string.classPoints__failures__budget),
    PointsRange("points:range", Res.string.classPoints__failures__range),
    PointsNotTeacher("points:not_teacher", Res.string.classPoints__failures__not_teacher),
    NoteOff("note:off", Res.string.classPoints__failures__note_off),
    NoteTooLong("note:too_long", Res.string.classPoints__failures__note_too_long),
    NoteHtml("note:html", Res.string.classPoints__failures__note_html),
    NoteLink("note:link", Res.string.classPoints__failures__note_link),
    Archived("space:archived", Res.string.classPoints__failures__archived),
    SignedOut("signed_out", Res.string.spaces__failures__signed_out),
    NotActive(null, Res.string.spaces__failures__not_active),
    TooMany(null, Res.string.spaces__failures__too_many_unknown),
    Unreachable(null, Res.string.spaces__failures__unreachable),
}

/** What [failure] means. */
fun classProblemFor(failure: DataResult.Failure): ClassProblem =
    ClassProblem.entries.firstOrNull { it.hint != null && it.hint == failure.hint }
        ?: when (failure.problem) {
            DataProblem.SignedOut -> ClassProblem.SignedOut
            DataProblem.NotAllowed, DataProblem.Paused -> ClassProblem.NotActive
            DataProblem.TooMany -> ClassProblem.TooMany
            else -> ClassProblem.Unreachable
        }
