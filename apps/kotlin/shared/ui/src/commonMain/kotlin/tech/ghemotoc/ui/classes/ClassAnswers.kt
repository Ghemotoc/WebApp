/*
 * What the database answers about a class: its contest, its points, its homework and its invite
 * codes (S1-E16-25; the website's src/features/class-competitions/ and src/features/class-points/).
 * Who calls it: ClassRepository reads them; the class screens draw them.
 * What it calls next: nothing. ClassRulesTest covers the functions here.
 */
package tech.ghemotoc.ui.classes

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/** What a contest is at now. */
@Serializable
enum class ContestPhase {
    @SerialName("upcoming")
    Upcoming,

    @SerialName("open")
    Open,

    @SerialName("judging")
    Judging,
}

/** One thing the teacher scores. @property maxPoints the most a work can get for it. */
@Serializable
data class ContestCriterion(
    val id: String,
    val label: String,
    @SerialName("max_points") val maxPoints: Int = 0,
    val description: String = "",
    val outcomes: List<String> = emptyList(),
)

/** The contest that runs in the class now. */
@Serializable
data class RunningContest(
    val id: String,
    val name: String,
    @SerialName("starts_at") val startsAt: String? = null,
    @SerialName("ends_at") val endsAt: String? = null,
    val phase: ContestPhase = ContestPhase.Open,
    val criteria: List<ContestCriterion> = emptyList(),
    @SerialName("is_entrant") val isEntrant: Boolean? = null,
    @SerialName("can_join") val canJoin: Boolean = false,
    @SerialName("can_leave") val canLeave: Boolean = false,
)

/** The chapter that won. */
@Serializable
data class WinningChapter(
    val title: String? = null,
    @SerialName("story_title") val storyTitle: String,
    @SerialName("story_slug") val storySlug: String,
    @SerialName("chapter_code") val chapterCode: String,
)

/** What a pupil or a work got. */
@Serializable
enum class ClassResult {
    @SerialName("participant")
    Participant,

    @SerialName("finalist")
    Finalist,

    @SerialName("winner")
    Winner,

    @SerialName("readers_choice")
    ReadersChoice,
}

/** A contest with its results out. @property winner null where nobody is a winner, below the 8th grade. */
@Serializable
data class PublishedContest(
    val id: String,
    val name: String,
    val winner: String? = null,
    @SerialName("winning_chapter") val chapter: WinningChapter? = null,
    @SerialName("readers_choice") val readersChoice: List<String> = emptyList(),
    @SerialName("my_result") val myResult: ClassResult? = null,
)

/** The contests of a class. @property winnersAllowed false for the younger grades, where everyone is a contestant. */
@Serializable
data class ContestsAnswer(
    @SerialName("winners_allowed") val winnersAllowed: Boolean = true,
    val running: RunningContest? = null,
    val published: List<PublishedContest> = emptyList(),
)

/** Points this pupil gave this week. */
@Serializable
data class GivenPoints(
    @SerialName("story_slug") val storySlug: String,
    @SerialName("story_title") val storyTitle: String,
    @SerialName("chapter_code") val chapterCode: String,
    @SerialName("writer_handle") val writerHandle: String,
    @SerialName("writer_name") val writerName: String? = null,
    val points: Int = 0,
)

/** The class's points for this reader. @property left null for the teacher, who gives none here. */
@Serializable
data class PointsSummary(
    val enabled: Boolean = false,
    val role: String = PUPIL,
    val budget: Int = 0,
    val left: Int? = null,
    val given: List<GivenPoints>? = null,
) {
    /** True for the one who runs the class. */
    val isTeacher: Boolean get() = role == TEACHER
}

private const val PUPIL = "pupil"
private const val TEACHER = "teacher"

/** A thread with a day it is due. */
@Serializable
data class HomeworkAnswer(val number: Long, @SerialName("due_at") val dueAt: String? = null)

/** What an invite code opens. */
@Serializable
data class InviteAnswer(val status: String, val space: InvitedClass? = null) {
    /** True for a code that still lets somebody in. */
    val isValid: Boolean get() = status == "valid" && space != null

    /** True for a code that was right once. */
    val hasEnded: Boolean get() = status == "ended"
}

/** The class behind a code; its name is the only thing an outsider sees. */
@Serializable
data class InvitedClass(val slug: String, val name: String)

/** After joining. @property canRead false while a parent or guardian hasn't said yes. */
@Serializable
data class JoinedClass(val slug: String, @SerialName("can_read") val canRead: Boolean = false)

/** The question a winner sees once. @property storyTitle null when no chapter was named. */
@Serializable
data class WinnerNotice(
    @SerialName("competition_id") val contestId: String,
    val name: String,
    @SerialName("teacher_name") val teacherName: String? = null,
    @SerialName("story_title") val storyTitle: String? = null,
    @SerialName("story_slug") val storySlug: String? = null,
    @SerialName("chapter_code") val chapterCode: String? = null,
)

/** Where an ending contest stands, for its line of words. */
enum class ContestTime { Opens, Closes, ClosesToday, Judging }

/** What to say about the contest's days. @param isToday whether a moment is today on this phone. */
fun contestTime(contest: RunningContest, isToday: (String) -> Boolean): ContestTime = when (contest.phase) {
    ContestPhase.Upcoming -> ContestTime.Opens
    ContestPhase.Judging -> ContestTime.Judging
    ContestPhase.Open -> if (contest.endsAt?.let(isToday) == true) ContestTime.ClosesToday else ContestTime.Closes
}

/** How a code is sent: people type it in small letters, with spaces, or paste its whole link. */
fun tidyCode(typed: String): String = typed.trim().substringAfterLast('/').substringBefore('?').filterNot { it.isWhitespace() }

/** A class a story can be shared with. */
@Serializable
data class ClassChoice(val slug: String, val name: String)

/**
 * A story's class, from story_class_share().
 *
 * @property isClassOnly true while only a class reads the story.
 * @property schoolClass that class, or null for a deleted one.
 * @property choices the member's classes that take a story now.
 */
@Serializable
data class StoryClassShare(
    @SerialName("class_only") val isClassOnly: Boolean = false,
    @SerialName("class") val schoolClass: ClassChoice? = null,
    val choices: List<ClassChoice> = emptyList(),
)
