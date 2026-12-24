/*
 * Puts the member's own chapters out, schedules them and takes them back (S1-E16-14; stories
 * S1-E3-03 and CALM-6 on the website, src/features/writing/api/chapters.ts and lastChapter.ts).
 * Who calls it: ChapterPublisher.
 * What it calls next: the same database functions as the website: publish_chapter(),
 * schedule_chapter(), cancel_schedule(), update_published_chapter(), unpublish_chapter(),
 * set_chapter_last(), my_chapter_last_state() and chapter_followers_to_tell(). They hold every
 * rule about who may publish what.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.CancelScheduleRpc
import tech.ghemotoc.core.database.ChapterFollowersToTellRpc
import tech.ghemotoc.core.database.MyChapterLastStateRpc
import tech.ghemotoc.core.database.PublishChapterRpc
import tech.ghemotoc.core.database.ScheduleChapterRpc
import tech.ghemotoc.core.database.SetChapterLastRpc
import tech.ghemotoc.core.database.UnpublishChapterRpc
import tech.ghemotoc.core.database.UpdatePublishedChapterRpc
import kotlin.time.Instant

/** The columns that say where a chapter stands, and who can open its story. */
private const val STANDING_COLUMNS =
    "status,layout,scheduled_for,last_published_at,unpublished_at,deleted_at,stories!inner(visibility)"

/** The layouts made of fields: only the website can check that they are complete (COOK-2a, 3a). */
private val layoutsWithFields = setOf("recipe", "how_to")

/**
 * What a writer needs to know before a chapter goes out.
 *
 * @property stage draft, scheduled, published or unpublished.
 * @property scheduledFor when it goes out; null unless it is scheduled.
 * @property lastPublishedAt when it last went out; null when it never did.
 * @property isStoryPrivate only the writer can open the story, so publishing shows it to nobody.
 * @property isMadeOfFields a recipe or a how-to guide, which goes out from the website.
 * @property last the last-chapter mark, or null when it couldn't be read.
 * @property followersToTell how many people hear when it goes out, or null when not counted.
 */
data class ChapterStanding(
    val stage: ChapterStage,
    val scheduledFor: Instant?,
    val lastPublishedAt: Instant?,
    val isStoryPrivate: Boolean,
    val isMadeOfFields: Boolean,
    val last: LastChapterMark?,
    val followersToTell: Int?,
)

/**
 * The "This is the last chapter" mark, seen from one chapter (CALM-6).
 *
 * @property number the number readers will see on this chapter.
 * @property isLast this chapter has the mark.
 * @property canMark it may take the mark: nothing after it is out or scheduled.
 * @property markedNumber the number of an earlier chapter that has the mark, else null.
 * @property originalIsLast the chapter this one translates has the mark.
 */
@Serializable
data class LastChapterMark(
    val number: Int,
    @SerialName("is_last") val isLast: Boolean = false,
    @SerialName("can_mark") val canMark: Boolean = false,
    @SerialName("marked_number") val markedNumber: Int? = null,
    @SerialName("original_is_last") val originalIsLast: Boolean = false,
)

/** What the database says after a publishing step. */
enum class PublishAnswer { Done, NotActive, NotFound, Empty, WrongState, BadTime, OriginalNotPublished, NotLast, AdultNeeds18, Unknown }

/** The database's words for each answer; a newer one reads as Unknown. */
private val answersByName = mapOf(
    "ok" to PublishAnswer.Done,
    "not_active" to PublishAnswer.NotActive,
    "not_found" to PublishAnswer.NotFound,
    "empty" to PublishAnswer.Empty,
    "wrong_state" to PublishAnswer.WrongState,
    "bad_time" to PublishAnswer.BadTime,
    "original_not_published" to PublishAnswer.OriginalNotPublished,
    "not_last" to PublishAnswer.NotLast,
    "adult_needs_18" to PublishAnswer.AdultNeeds18,
)

/** The JSON every publishing function answers. */
@Serializable
private data class OutcomeRow(val outcome: String) {
    fun toAnswer(): PublishAnswer = answersByName[outcome] ?: PublishAnswer.Unknown
}

/** Who can open the story. */
@Serializable
private data class StoryVisibility(val visibility: String = "public")

/** A chapter's row, for its standing. */
@Serializable
private data class StandingRow(
    val status: String,
    val layout: String = "prose",
    @SerialName("scheduled_for") val scheduledFor: String? = null,
    @SerialName("last_published_at") val lastPublishedAt: String? = null,
    @SerialName("unpublished_at") val unpublishedAt: String? = null,
    @SerialName("deleted_at") val deletedAt: String? = null,
    val stories: StoryVisibility = StoryVisibility(),
) {
    fun toStanding(last: LastChapterMark?, followersToTell: Int?) = ChapterStanding(
        stage = chapterStageOf(status, unpublishedAt),
        scheduledFor = scheduledFor?.let(Instant::parseOrNull),
        lastPublishedAt = lastPublishedAt?.let(Instant::parseOrNull),
        isStoryPrivate = stories.visibility == "private",
        isMadeOfFields = layout in layoutsWithFields,
        last = last,
        followersToTell = followersToTell,
    )
}

/** Reads where a chapter stands and changes it. */
class PublishingRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /**
     * Where chapter [code] stands; NotFound for a deleted or unknown one. The mark and the number
     * of followers are extras: when they can't be read, the chapter can still go out.
     */
    suspend fun standing(code: String): DataResult<ChapterStanding> {
        val rows = when (val answer = tables.rowsWhere("chapters", STANDING_COLUMNS, "code", code, StandingRow.serializer())) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value
        }
        val row = rows.firstOrNull { it.deletedAt == null } ?: return DataResult.Failure(DataProblem.NotFound)
        return DataResult.Success(row.toStanding(lastMark(code), followersToTell(code)))
    }

    private suspend fun lastMark(code: String): LastChapterMark? = calls.call(
        MyChapterLastStateRpc.NAME,
        MyChapterLastStateRpc.Args(code),
        MyChapterLastStateRpc.Args.serializer(),
        LastChapterMark.serializer().nullable,
    ).valueOrNull()

    private suspend fun followersToTell(code: String): Int? = calls.call(
        ChapterFollowersToTellRpc.NAME,
        ChapterFollowersToTellRpc.Args(code),
        ChapterFollowersToTellRpc.Args.serializer(),
        Int.serializer().nullable,
    ).valueOrNull()

    /** Carries out [step] on chapter [code]. The text that goes out is the one in the account. */
    suspend fun carryOut(code: String, step: PublishStep): DataResult<PublishAnswer> = when (step) {
        is PublishStep.Publish -> change(
            PublishChapterRpc.NAME,
            PublishChapterRpc.Args(step.asLast, code, step.tellFollowers),
            PublishChapterRpc.Args.serializer(),
        )
        is PublishStep.Schedule -> change(
            ScheduleChapterRpc.NAME,
            ScheduleChapterRpc.Args(step.asLast, code, step.at.toString(), step.tellFollowers),
            ScheduleChapterRpc.Args.serializer(),
        )
        is PublishStep.MarkLast ->
            change(SetChapterLastRpc.NAME, SetChapterLastRpc.Args(code, step.isLast), SetChapterLastRpc.Args.serializer())
        PublishStep.CancelSchedule ->
            change(CancelScheduleRpc.NAME, CancelScheduleRpc.Args(code), CancelScheduleRpc.Args.serializer())
        PublishStep.Update ->
            change(UpdatePublishedChapterRpc.NAME, UpdatePublishedChapterRpc.Args(code), UpdatePublishedChapterRpc.Args.serializer())
        PublishStep.Unpublish ->
            change(UnpublishChapterRpc.NAME, UnpublishChapterRpc.Args(code), UnpublishChapterRpc.Args.serializer())
    }

    /** One call to a function that answers {"outcome": …}. */
    private suspend fun <A> change(name: String, args: A, argsSerializer: KSerializer<A>): DataResult<PublishAnswer> =
        calls.call(name, args, argsSerializer, OutcomeRow.serializer()).map { it.toAnswer() }
}

/** The value, or null when the call failed. */
private fun <T> DataResult<T>.valueOrNull(): T? = (this as? DataResult.Success)?.value
