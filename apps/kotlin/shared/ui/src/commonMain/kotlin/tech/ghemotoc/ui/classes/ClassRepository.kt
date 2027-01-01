/*
 * Reads a class, and joins, gives points and enters contests (S1-E16-25; the website's
 * src/features/spaces/, src/features/class-points/ and src/features/class-competitions/).
 * Who calls it: JoinClassLoader, ClassRoomLoader, ClassStoriesLoader and ChapterPointsLoader.
 * What it calls next: the same database functions as the website, which decide who sees what.
 */
package tech.ghemotoc.ui.classes

import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.json.JsonElement
import tech.ghemotoc.core.database.ClassChapterPointsRpc
import tech.ghemotoc.core.database.ClassCompetitionsRpc
import tech.ghemotoc.core.database.ClassInvitePreviewRpc
import tech.ghemotoc.core.database.ClassPointsSummaryRpc
import tech.ghemotoc.core.database.ClassSpaceAssignmentsRpc
import tech.ghemotoc.core.database.ClassSpaceStoriesRpc
import tech.ghemotoc.core.database.ClassWinnerNoticeRpc
import tech.ghemotoc.core.database.DismissClassWinnerNoticeRpc
import tech.ghemotoc.core.database.GiveClassPointsRpc
import tech.ghemotoc.core.database.JoinClassCompetitionRpc
import tech.ghemotoc.core.database.JoinClassSpaceRpc
import tech.ghemotoc.core.database.LeaveClassCompetitionRpc
import tech.ghemotoc.core.database.SetStoryClassRpc
import tech.ghemotoc.core.database.SetTeacherPointsRpc
import tech.ghemotoc.core.database.StoryClassShareRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** The word set_teacher_points() takes for a chapter. */
private const val CHAPTER = "chapter"

/** The classes. */
class ClassRepository(private val calls: DatabaseCalls) {
    /** What a code opens. */
    suspend fun invite(code: String): DataResult<InviteAnswer> = calls.call(
        ClassInvitePreviewRpc.NAME,
        ClassInvitePreviewRpc.Args(code),
        ClassInvitePreviewRpc.Args.serializer(),
        InviteAnswer.serializer(),
    )

    /** Joins with a code. */
    suspend fun join(code: String): DataResult<JoinedClass> =
        calls.call(JoinClassSpaceRpc.NAME, JoinClassSpaceRpc.Args(code), JoinClassSpaceRpc.Args.serializer(), JoinedClass.serializer())

    /** The contests; null for somebody who isn't in the class. */
    suspend fun contests(slug: String): DataResult<ContestsAnswer?> = calls.call(
        ClassCompetitionsRpc.NAME,
        ClassCompetitionsRpc.Args(slug),
        ClassCompetitionsRpc.Args.serializer(),
        ContestsAnswer.serializer().nullable,
    )

    /** Enters a contest. */
    suspend fun enterContest(contestId: String): DataResult<Unit> = calls.call(
        JoinClassCompetitionRpc.NAME,
        JoinClassCompetitionRpc.Args(contestId),
        JoinClassCompetitionRpc.Args.serializer(),
        JsonElement.serializer().nullable,
    ).map { }

    /** Steps out of a contest. */
    suspend fun leaveContest(contestId: String): DataResult<Unit> = calls.call(
        LeaveClassCompetitionRpc.NAME,
        LeaveClassCompetitionRpc.Args(contestId),
        LeaveClassCompetitionRpc.Args.serializer(),
        JsonElement.serializer().nullable,
    ).map { }

    /** The question for a winner who hasn't seen it, or null. */
    suspend fun winnerNotice(slug: String): DataResult<WinnerNotice?> = calls.call(
        ClassWinnerNoticeRpc.NAME,
        ClassWinnerNoticeRpc.Args(slug),
        ClassWinnerNoticeRpc.Args.serializer(),
        WinnerNotice.serializer().nullable,
    )

    /** The winner has seen it, so it never comes back. */
    suspend fun winnerNoticeSeen(contestId: String): DataResult<Unit> = calls.call(
        DismissClassWinnerNoticeRpc.NAME,
        DismissClassWinnerNoticeRpc.Args(contestId),
        DismissClassWinnerNoticeRpc.Args.serializer(),
        JsonElement.serializer().nullable,
    ).map { }

    /** The points of the class for this reader; null for somebody who isn't in it. */
    suspend fun points(slug: String): DataResult<PointsSummary?> = calls.call(
        ClassPointsSummaryRpc.NAME,
        ClassPointsSummaryRpc.Args(slug),
        ClassPointsSummaryRpc.Args.serializer(),
        PointsSummary.serializer().nullable,
    )

    /** The threads with a day they are due. */
    suspend fun homework(slug: String): DataResult<List<HomeworkAnswer>> = calls.call(
        ClassSpaceAssignmentsRpc.NAME,
        ClassSpaceAssignmentsRpc.Args(slug),
        ClassSpaceAssignmentsRpc.Args.serializer(),
        ListSerializer(HomeworkAnswer.serializer()),
    )

    /** The stories only this class reads. */
    suspend fun stories(slug: String): DataResult<List<StoryCardAnswer>> = calls.call(
        ClassSpaceStoriesRpc.NAME,
        ClassSpaceStoriesRpc.Args(slug),
        ClassSpaceStoriesRpc.Args.serializer(),
        ListSerializer(StoryCardAnswer.serializer()),
    )

    /** Which class the member's own story is shared with, and the classes it can go to. */
    suspend fun storyShare(storySlug: String): DataResult<StoryClassShare> = calls.call(
        StoryClassShareRpc.NAME,
        StoryClassShareRpc.Args(storySlug),
        StoryClassShareRpc.Args.serializer(),
        StoryClassShare.serializer(),
    )

    /** Shares the member's own story with a class, or makes it public with no [classSlug]. */
    suspend fun shareStory(storySlug: String, classSlug: String?): DataResult<Unit> = calls.call(
        SetStoryClassRpc.NAME,
        SetStoryClassRpc.Args(classSlug = classSlug, storySlug = storySlug),
        SetStoryClassRpc.Args.serializer(),
        JsonElement.serializer().nullable,
    ).map { }

    /** The points of one chapter; null when it isn't shared with a class that has them. */
    suspend fun chapterPoints(chapterId: String): DataResult<ChapterPointsAnswer?> = calls.call(
        ClassChapterPointsRpc.NAME,
        ClassChapterPointsRpc.Args(chapterId),
        ClassChapterPointsRpc.Args.serializer(),
        ChapterPointsAnswer.serializer().nullable,
    )

    /** Gives a classmate's chapter points; none takes them back. */
    suspend fun givePoints(chapterId: String, points: Int, note: String?): DataResult<ChapterPointsAnswer?> = calls.call(
        GiveClassPointsRpc.NAME,
        GiveClassPointsRpc.Args(newNote = note, newPoints = points.toDouble(), targetChapterId = chapterId),
        GiveClassPointsRpc.Args.serializer(),
        ChapterPointsAnswer.serializer().nullable,
    )

    /** The teacher's points for a chapter; null removes them. */
    suspend fun setTeacherPoints(chapterId: String, points: Int?, note: String?): DataResult<Unit> = calls.call(
        SetTeacherPointsRpc.NAME,
        SetTeacherPointsRpc.Args(newNote = note, newPoints = points?.toDouble(), targetId = chapterId, targetKind = CHAPTER),
        SetTeacherPointsRpc.Args.serializer(),
        JsonElement.serializer().nullable,
    ).map { }
}
