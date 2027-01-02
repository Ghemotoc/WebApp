/*
 * Starting, changing, deleting and restoring the member's own stories (S1-E16-35; the website's
 * src/features/writing/api/stories.ts).
 * Who calls it: the window for a new story, Story settings and Recently deleted, through
 * GhemotocBackend.ownStories.
 * What it calls next: create_story(), update_my_story() and the set_my_story_…() functions, which
 * hold every rule. Anything left out of a change keeps its value, so one screen can't undo another.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonObjectBuilder
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.encodeToJsonElement
import kotlinx.serialization.json.put
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.AgeBandRpc
import tech.ghemotoc.core.database.CoverKind
import tech.ghemotoc.core.database.CoverTitleFont
import tech.ghemotoc.core.database.CreateStoryRpc
import tech.ghemotoc.core.database.DeleteMyStoryRpc
import tech.ghemotoc.core.database.RestoreMyStoryRpc
import tech.ghemotoc.core.database.SetChapterRatingRpc
import tech.ghemotoc.core.database.SetMyStoryAppOnlyRpc
import tech.ghemotoc.core.database.SetMyStoryCoverLookRpc
import tech.ghemotoc.core.database.SetMyStoryGenresRpc
import tech.ghemotoc.core.database.SetMyStoryHiddenCountriesRpc
import tech.ghemotoc.core.database.SetMyStoryMoodsRpc
import tech.ghemotoc.core.database.SetMyStorySetInCountriesRpc
import tech.ghemotoc.core.database.SetMyStoryVisibilityRpc
import tech.ghemotoc.core.database.StartStoryFromPromptRpc
import tech.ghemotoc.core.database.StoryListGenresRpc
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.core.database.StoryVisibility
import tech.ghemotoc.core.database.UpdateMyStoryRpc
import tech.ghemotoc.core.database.WorldLanguageCodesRpc
import kotlin.time.Clock

/** The hint create_story() gives when only an adult can give the rating (ADULT-18a). */
const val RATING_TOO_HIGH: String = "rating_too_high_for_age"

/** The feature flag that lets a writer keep a story in the app only (S1-E3-08). */
private const val APP_ONLY_FLAG = "app_only_stories"

/**
 * What a writer answered about a new story.
 *
 * @property storyId made by the form: it picks the cover.
 * @property promptId the writing prompt it starts from, or null.
 * @property genres at most three; none for a book of poems.
 * @property moods at most two.
 */
data class NewStory(
    val storyId: String,
    val categorySlug: String,
    val languageCode: String,
    val title: String,
    val blurb: String,
    val tags: List<String>,
    val setIn: List<String>,
    val look: StoryCoverLook,
    val picture: ReadyPicture?,
    val visibility: StoryVisibility,
    val isAppOnly: Boolean,
    val labels: StoryLabels,
    val promptId: String? = null,
    val genres: List<String> = emptyList(),
    val moods: List<String> = emptyList(),
)

/**
 * A story that was made.
 *
 * @property chapterCode its first chapter, or null when that one couldn't be made.
 * @property hasEverything false when the story is there and one of its settings isn't, so the
 *   writer has to look at Story settings.
 */
data class MadeStory(val slug: String, val chapterCode: String?, val hasEverything: Boolean)

/** What the database says to a chapter's own rating. */
enum class ChapterRatingAnswer(internal val word: String) {
    Saved("ok"),
    BelowBook("below_book"),
    TooHighForAge("too_high_for_age"),
    Gone("not_found"),
}

/** The answer of most functions here. */
@Serializable
private data class StoryOutcome(val outcome: String, val slug: String? = null)

/** One genre in use, and on how many stories the member may see. */
@Serializable
private data class GenreUse(val slug: String, @SerialName("story_count") val storyCount: Int = 0)

/** The address of a story. */
@Serializable
private data class SlugRow(val slug: String)

/** Reads and changes the member's own stories. */
class OwnStoryRepository(
    private val calls: DatabaseCalls,
    private val tables: TableReads,
    private val pictures: PictureUploadRepository,
    private val writing: WritingRepository,
) {
    private val changeCount = MutableStateFlow(0)
    private val deletedLast = MutableStateFlow<DeletedStory?>(null)

    /** Goes up with every story that was made or changed, so the lists of stories read again. */
    val changes: StateFlow<Int> = changeCount.asStateFlow()

    /** The story deleted a moment ago, until the Write page has said so; null when there is none. */
    val justDeleted: StateFlow<DeletedStory?> = deletedLast.asStateFlow()

    /** The Write page has said that a story was deleted. */
    fun deletionShown() {
        deletedLast.value = null
    }

    /** What the writer set about the story [slug]; NotFound for a deleted or unknown one. */
    suspend fun details(slug: String): DataResult<StoryDetails> =
        tables.rowsWhere("stories", DETAIL_COLUMNS, "slug", slug, DetailRow.serializer()).then { rows ->
            val row = rows.firstOrNull { it.deletedAt == null }
            if (row == null) DataResult.Failure(DataProblem.NotFound) else DataResult.Success(row.toDetails())
        }

    /** The writer's age group, which decides the ratings they may give; unknown when it can't be read. */
    suspend fun ageBand(): AgeBand =
        (calls.call(AgeBandRpc.NAME, null, AgeBandRpc.result) as? DataResult.Success)?.value ?: AgeBand.UNKNOWN

    /** True while writers can keep a story in the app only. */
    suspend fun canBeAppOnly(): Boolean {
        val flags = tables.rowsWhere("feature_flags", "key,is_enabled", "key", APP_ONLY_FLAG, FlagRow.serializer())
        return (flags as? DataResult.Success)?.value?.any { it.isEnabled } == true
    }

    /** How many stories carry each genre in use, for the suggestions; empty when it can't be read. */
    suspend fun genreUse(): Map<String, Int> {
        val answer = calls.call(StoryListGenresRpc.NAME, null, ListSerializer(GenreUse.serializer()))
        return (answer as? DataResult.Success)?.value.orEmpty().associate { it.slug to it.storyCount }
    }

    /** The code of every language a story can be in. */
    suspend fun languageCodes(): DataResult<List<String>> =
        calls.call(WorldLanguageCodesRpc.NAME, null, WorldLanguageCodesRpc.result)

    /**
     * Makes the story, then its other settings, its cover and its first chapter.
     *
     * Only a story that wasn't made is a failure. After that the story is there, so a step that
     * fails is told in the answer and never makes a second story.
     */
    suspend fun create(new: NewStory): DataResult<MadeStory> =
        makeStory(new).then { slug ->
            val isSet = setExtras(slug, new)
            val hasCover = setNewCover(slug, new)
            val chapter = writing.createChapter(slug) as? DataResult.Success
            changeCount.update { it + 1 }
            DataResult.Success(MadeStory(slug, chapter?.value, hasEverything = isSet && hasCover))
        }

    private suspend fun makeStory(new: NewStory): DataResult<String> {
        val args = CreateStoryRpc.Args(
            blurb = new.blurb,
            categorySlug = new.categorySlug,
            cover = coverJson(if (new.look.kind == CoverKind.UPLOAD) StoryCoverLook() else new.look, path = null),
            labels = new.labels.toJson(),
            languageCode = new.languageCode,
            storyId = new.storyId,
            tagNames = new.tags,
            title = new.title,
        )
        val answer = calls.call(CreateStoryRpc.NAME, args, CreateStoryRpc.Args.serializer(), StoryOutcome.serializer())
            .then { row -> row.slug?.let { DataResult.Success(it) } ?: failureOf(row.outcome) }
        // The connection can drop after the story was made: the form's own ID tells, so a second
        // press goes on with that story and never makes another.
        return if (answer is DataResult.Failure) alreadyMade(new.storyId) ?: answer else answer
    }

    /** The story with this ID, or null when there is none. */
    private suspend fun alreadyMade(storyId: String): DataResult<String>? {
        val rows = tables.rowsWhere("stories", "slug", "id", storyId, SlugRow.serializer())
        return (rows as? DataResult.Success)?.value?.firstOrNull()?.let { DataResult.Success(it.slug) }
    }

    /** The settings create_story() doesn't take; only what differs from a new story's own values. */
    private suspend fun setExtras(slug: String, new: NewStory): Boolean {
        val answers = listOfNotNull(
            if (new.visibility != StoryVisibility.PUBLIC) setVisibility(slug, new.visibility) else null,
            if (new.isAppOnly) setAppOnly(slug, true) else null,
            if (new.setIn.isNotEmpty()) setSetIn(slug, new.setIn) else null,
            // The database refuses an 18+ genre on a younger story: the writer then sees Story settings.
            if (new.genres.isNotEmpty()) setGenres(slug, new.genres) else null,
            if (new.moods.isNotEmpty()) setMoods(slug, new.moods) else null,
        )
        val hasPrompt = new.promptId == null || tieToPrompt(slug, new.promptId)
        return hasPrompt && answers.all { it is DataResult.Success }
    }

    /** Lets the story remember the prompt it starts from; false when the prompt is gone or the call fails. */
    private suspend fun tieToPrompt(slug: String, promptId: String): Boolean {
        val args = StartStoryFromPromptRpc.Args(promptId = promptId, storySlug = slug)
        val answer = calls.call(
            StartStoryFromPromptRpc.NAME,
            args,
            StartStoryFromPromptRpc.Args.serializer(),
            StartStoryFromPromptRpc.result,
        )
        return (answer as? DataResult.Success)?.value == true
    }

    private suspend fun setNewCover(slug: String, new: NewStory): Boolean {
        val isUsual = new.look.kind == CoverKind.AUTOMATIC && new.look.titleFont == CoverTitleFont.READING
        if (isUsual) return true
        // create_story() already has what is behind the title, except a picture: that needs the story first.
        val isPicture = new.look.kind == CoverKind.UPLOAD
        val answer = if (isPicture) setCover(slug, new.storyId, new.look, new.picture) else setLook(slug, new.look)
        return answer is DataResult.Success
    }

    /**
     * Changes the cover: first the picture, then what is behind the title, then the look.
     * @param picture a new picture, or null to keep the one that is there.
     */
    suspend fun setCover(slug: String, storyId: String, look: StoryCoverLook, picture: ReadyPicture?): DataResult<Unit> {
        // A look on a picture that is already there needs only the last step.
        if (look.kind == CoverKind.UPLOAD && picture == null) return setLook(slug, look)
        val path = if (picture == null) {
            DataResult.Success(null)
        } else {
            pictures.send(PicturePlace.Cover, storyId, picture).map { it.path }
        }
        return path
            .then { sent -> change(slug) { put("cover", coverJson(look, sent)) } }
            .then { setLook(slug, look) }
    }

    private suspend fun setLook(slug: String, look: StoryCoverLook): DataResult<Unit> = settle(
        SetMyStoryCoverLookRpc.NAME,
        SetMyStoryCoverLookRpc.Args(slug, look.style, look.titleFont),
        SetMyStoryCoverLookRpc.Args.serializer(),
    )

    /** Changes the title; a link that was shared keeps working. */
    suspend fun setTitle(slug: String, title: String): DataResult<Unit> = change(slug) { put("title", title) }

    /** Changes the blurb. */
    suspend fun setBlurb(slug: String, blurb: String): DataResult<Unit> = change(slug) { put("blurb", blurb) }

    /** Changes the category. */
    suspend fun setCategory(slug: String, category: String): DataResult<Unit> =
        change(slug) { put("category_slug", category) }

    /** Changes the tags to exactly [tags]. */
    suspend fun setTags(slug: String, tags: List<String>): DataResult<Unit> =
        change(slug) { put("tag_names", DataJson.encodeToJsonElement(tags)) }

    /** Says whether the story is finished. */
    suspend fun setCompleted(slug: String, isCompleted: Boolean): DataResult<Unit> =
        change(slug) { put("completion_status", if (isCompleted) "completed" else "ongoing") }

    /** Changes who can comment. */
    suspend fun setComments(slug: String, rule: CommentRule): DataResult<Unit> = change(slug) {
        put("comments_enabled", rule != CommentRule.Nobody)
        // Turning comments off keeps who could comment, for when they come back on.
        if (rule != CommentRule.Nobody) {
            put("comment_audience", if (rule == CommentRule.Followers) "followers" else "everyone")
        }
    }

    /** Pauses new comments from now, or opens them again. */
    suspend fun setCommentPause(slug: String, pause: CommentPause): DataResult<Unit> =
        change(slug) { put("comments_pause", pause.word) }

    /** Changes the rating and the labels together, because they depend on each other. */
    suspend fun setLabels(slug: String, labels: StoryLabels): DataResult<Unit> =
        change(slug) { put("labels", labels.toJson()) }

    /** Changes who can find and read it. */
    suspend fun setVisibility(slug: String, visibility: StoryVisibility): DataResult<Unit> = settle(
        SetMyStoryVisibilityRpc.NAME,
        SetMyStoryVisibilityRpc.Args(slug, visibility),
        SetMyStoryVisibilityRpc.Args.serializer(),
    )

    /** Keeps the story in the app, or opens it to the web too. */
    suspend fun setAppOnly(slug: String, isAppOnly: Boolean): DataResult<Unit> =
        settle(SetMyStoryAppOnlyRpc.NAME, SetMyStoryAppOnlyRpc.Args(slug, isAppOnly), SetMyStoryAppOnlyRpc.Args.serializer())

    /** Changes the genres to exactly [genres]; Refused for an 18+ genre on a younger story. */
    suspend fun setGenres(slug: String, genres: List<String>): DataResult<Unit> = settle(
        SetMyStoryGenresRpc.NAME,
        SetMyStoryGenresRpc.Args(slug, genres),
        SetMyStoryGenresRpc.Args.serializer(),
    )

    /** Changes the moods to exactly [moods]. */
    suspend fun setMoods(slug: String, moods: List<String>): DataResult<Unit> = settle(
        SetMyStoryMoodsRpc.NAME,
        SetMyStoryMoodsRpc.Args(slug, moods),
        SetMyStoryMoodsRpc.Args.serializer(),
    )

    /** Changes the countries it takes place in. */
    suspend fun setSetIn(slug: String, countries: List<String>): DataResult<Unit> = settle(
        SetMyStorySetInCountriesRpc.NAME,
        SetMyStorySetInCountriesRpc.Args(countries, slug),
        SetMyStorySetInCountriesRpc.Args.serializer(),
    )

    /** Changes the countries where nobody finds it. */
    suspend fun setHiddenIn(slug: String, countries: List<String>): DataResult<Unit> = settle(
        SetMyStoryHiddenCountriesRpc.NAME,
        SetMyStoryHiddenCountriesRpc.Args(countries, slug),
        SetMyStoryHiddenCountriesRpc.Args.serializer(),
    )

    /** Hides the story from readers now; it is deleted for good after 30 days. @param title for [justDeleted]. */
    suspend fun delete(slug: String, title: String): DataResult<Unit> =
        settle(DeleteMyStoryRpc.NAME, DeleteMyStoryRpc.Args(slug), DeleteMyStoryRpc.Args.serializer()).map {
            deletedLast.value = DeletedStory(slug, title, Clock.System.now().toString())
        }

    /** Brings a deleted story back with its chapters; NotFound once the 30 days are over. */
    suspend fun restore(slug: String): DataResult<Unit> =
        settle(RestoreMyStoryRpc.NAME, RestoreMyStoryRpc.Args(slug), RestoreMyStoryRpc.Args.serializer())

    /** Gives one chapter its own rating. @param rating null to follow the book again. */
    suspend fun setChapterRating(code: String, rating: StoryRating?): DataResult<ChapterRatingAnswer> {
        // The generated Args can't hold "no rating", which the function takes.
        val wanted = rating?.let { DataJson.encodeToJsonElement(StoryRating.serializer(), it) } ?: JsonNull
        val args = buildJsonObject {
            put("chapter_code", code)
            put("new_rating", wanted)
        }
        return calls.call(SetChapterRatingRpc.NAME, args, SetChapterRatingRpc.result).map { word ->
            if (word == ChapterRatingAnswer.Saved.word) changeCount.update { it + 1 }
            ChapterRatingAnswer.entries.firstOrNull { it.word == word } ?: ChapterRatingAnswer.Gone
        }
    }

    /** Sends only what [changes] holds; the database keeps the rest. */
    private suspend fun change(slug: String, changes: JsonObjectBuilder.() -> Unit): DataResult<Unit> = settle(
        UpdateMyStoryRpc.NAME,
        UpdateMyStoryRpc.Args(buildJsonObject(changes), slug),
        UpdateMyStoryRpc.Args.serializer(),
    )

    /** Calls a function that answers with an outcome, and turns a "no" into a problem. */
    private suspend fun <A> settle(
        name: String,
        args: A,
        serializer: KSerializer<A>,
    ): DataResult<Unit> = calls.call(name, args, serializer, StoryOutcome.serializer()).then { row ->
        if (row.outcome !in goodOutcomes) return@then failureOf(row.outcome)
        changeCount.update { it + 1 }
        DataResult.Success(Unit)
    }

    private companion object {
        val goodOutcomes = setOf("ok", "saved")

        /** The problem behind an outcome that isn't good. */
        fun failureOf(outcome: String): DataResult.Failure = when (outcome) {
            "not_active" -> DataResult.Failure(DataProblem.NotAllowed)
            "not_found" -> DataResult.Failure(DataProblem.NotFound)
            else -> DataResult.Failure(DataProblem.Refused)
        }

        /** What is behind the title, as check_story_cover() takes it. */
        fun coverJson(look: StoryCoverLook, path: String?): JsonObject = buildJsonObject {
            put("kind", DataJson.encodeToJsonElement(CoverKind.serializer(), look.kind))
            if (look.kind == CoverKind.DRAWN) {
                put("design", look.design)
                put("background", look.background)
                put("accent", look.accent)
            }
            if (path != null) put("tall_path", path)
        }
    }
}
