/*
 * The languages of the member's own story, and the original beside each translated chapter
 * (S1-E16-40; stories TRANSLATE-1b and 1c, src/features/story-languages/api/ on the website).
 * Who calls it: the Languages pages of a story and the page where a chapter is translated, through
 * GhemotocBackend.storyLanguages.
 * What it calls next: the same database functions as the website. They answer only for the
 * member's own stories and hold every rule: one edition a language, and how many a story may have.
 * The translated words themselves are saved by ChapterSaver, like any other chapter.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.AddStoryLanguageRpc
import tech.ghemotoc.core.database.ChapterTranslationSourceRpc
import tech.ghemotoc.core.database.DeleteMyStoryRpc
import tech.ghemotoc.core.database.StartChapterTranslationRpc
import tech.ghemotoc.core.database.StoryLanguagesRpc
import tech.ghemotoc.core.database.StoryTranslationChaptersRpc
import tech.ghemotoc.core.database.UpdateStoryLanguageRpc

/**
 * A story in one language.
 *
 * @property slug this edition's own address.
 * @property isOriginal the language the story started in.
 * @property chaptersInStory how many chapters the original has.
 * @property isPublic readers can open at least one chapter of it.
 */
@Serializable
data class StoryEdition(
    val slug: String,
    @SerialName("language_code") val languageCode: String,
    val title: String = "",
    val blurb: String = "",
    @SerialName("is_first_edition") val isOriginal: Boolean = false,
    @SerialName("chapters_in_story") val chaptersInStory: Int = 0,
    @SerialName("chapters_published") val chaptersPublished: Int = 0,
    @SerialName("is_public") val isPublic: Boolean = false,
)

/** A story in every language it has. @property mostLanguages how many it may have. */
@Serializable
data class StoryEditions(
    @SerialName("languages_max") val mostLanguages: Int = 0,
    val editions: List<StoryEdition> = emptyList(),
) {
    /** The edition the story started as. */
    val original: StoryEdition? get() = editions.firstOrNull { it.isOriginal }

    /** The edition at the address [slug]. */
    fun named(slug: String): StoryEdition? = editions.firstOrNull { it.slug == slug }
}

/** How far the translation of one chapter is. */
enum class TranslationStage { NotStarted, Draft, Scheduled, Published }

/**
 * One chapter of the original, with its translation.
 *
 * @property number its place among the chapters of its kind.
 * @property code the translation's own code; null until it is started.
 */
@Serializable
data class TranslationChapter(
    private val number: Int = 0,
    val kind: String = "chapter",
    @SerialName("kind_number") private val kindNumber: Int? = null,
    @SerialName("original_code") val originalCode: String,
    @SerialName("original_title") private val storedOriginalTitle: String? = null,
    @SerialName("original_status") private val originalStatus: String = "",
    val code: String? = null,
    @SerialName("title") private val storedTitle: String? = null,
    private val status: String? = null,
) {
    /** The number readers see on it. */
    val shownNumber: Int get() = kindNumber ?: number

    /** Its title in the original. */
    val originalTitle: String get() = storedOriginalTitle.orEmpty()

    /** Its title in the translation; empty until there is one. */
    val title: String get() = storedTitle.orEmpty()

    /** Readers have the original, so the translation may go out. */
    val isOriginalPublished: Boolean get() = originalStatus == "published"

    /** How far the translation is. */
    val stage: TranslationStage
        get() = when (status) {
            null -> TranslationStage.NotStarted
            "published" -> TranslationStage.Published
            "scheduled" -> TranslationStage.Scheduled
            else -> TranslationStage.Draft
        }
}

/** The chapter a translation is made from. */
@Serializable
data class OriginalChapter(
    @SerialName("language_code") val languageCode: String,
    @SerialName("story_slug") val storySlug: String,
    @SerialName("title") private val storedTitle: String? = null,
    @SerialName("body") private val storedBody: String? = null,
    @SerialName("is_published") val isPublished: Boolean = false,
) {
    val title: String get() = storedTitle.orEmpty()
    val body: String get() = storedBody.orEmpty()
}

/** The original of one translated chapter. @property languageCode the language it is translated into. */
@Serializable
data class TranslationSource(@SerialName("language_code") val languageCode: String, val original: OriginalChapter)

/** What became of a new language, a changed title or a removed language. */
sealed interface LanguageAnswer {
    /** Done. @property slug the edition's address, when it is new. */
    data class Done(val slug: String?) : LanguageAnswer

    /** The story has that language already. */
    data object Taken : LanguageAnswer

    /** The story has as many languages as it may have. */
    data object TooMany : LanguageAnswer

    /** This account can't write now. */
    data object NotActive : LanguageAnswer

    /** No answer, or the story is gone. */
    data object Failed : LanguageAnswer
}

/** The JSON these functions answer. */
@Serializable
private data class LanguageOutcome(val outcome: String, val slug: String? = null, val code: String? = null) {
    fun toAnswer(): LanguageAnswer = when (outcome) {
        "ok" -> LanguageAnswer.Done(slug)
        "language_taken" -> LanguageAnswer.Taken
        "too_many" -> LanguageAnswer.TooMany
        "not_active" -> LanguageAnswer.NotActive
        else -> LanguageAnswer.Failed
    }
}

/** Reads and changes the languages of the member's own stories. */
class StoryLanguagesRepository(private val calls: DatabaseCalls) {
    /** Every language of the story at [storySlug], the original's address or a translation's. */
    suspend fun editions(storySlug: String): DataResult<StoryEditions> = calls.call(
        StoryLanguagesRpc.NAME,
        StoryLanguagesRpc.Args(storySlug),
        StoryLanguagesRpc.Args.serializer(),
        StoryEditions.serializer().nullable,
    ).foundOrNot()

    /** Adds a language to the story, with its title and description. */
    suspend fun add(storySlug: String, languageCode: String, title: String, blurb: String): LanguageAnswer = change(
        AddStoryLanguageRpc.NAME,
        AddStoryLanguageRpc.Args(blurb, languageCode, storySlug, title),
        AddStoryLanguageRpc.Args.serializer(),
    )

    /** Changes the title and the description of the edition at [editionSlug]. */
    suspend fun describe(editionSlug: String, title: String, blurb: String): LanguageAnswer = change(
        UpdateStoryLanguageRpc.NAME,
        UpdateStoryLanguageRpc.Args(blurb, editionSlug, title),
        UpdateStoryLanguageRpc.Args.serializer(),
    )

    /**
     * Removes the translation at [editionSlug] with its chapters; it can come back for 30 days.
     * The original is a story of its own, so its address must never be given here.
     */
    suspend fun remove(editionSlug: String): LanguageAnswer =
        change(DeleteMyStoryRpc.NAME, DeleteMyStoryRpc.Args(editionSlug), DeleteMyStoryRpc.Args.serializer())

    /** The original's chapters, each with its translation in the edition at [editionSlug]. */
    suspend fun chapters(editionSlug: String): DataResult<List<TranslationChapter>> = calls.call(
        StoryTranslationChaptersRpc.NAME,
        StoryTranslationChaptersRpc.Args(editionSlug),
        StoryTranslationChaptersRpc.Args.serializer(),
        ListSerializer(TranslationChapter.serializer()).nullable,
    ).foundOrNot()

    /** Starts the translation of a chapter, or finds the one already started; its code. */
    suspend fun start(editionSlug: String, originalCode: String): DataResult<String> {
        val answer = calls.call(
            StartChapterTranslationRpc.NAME,
            StartChapterTranslationRpc.Args(originalCode, editionSlug),
            StartChapterTranslationRpc.Args.serializer(),
            LanguageOutcome.serializer(),
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> when {
                answer.value.code != null -> DataResult.Success(answer.value.code)
                answer.value.outcome == "not_active" -> DataResult.Failure(DataProblem.NotAllowed)
                else -> DataResult.Failure(DataProblem.NotFound)
            }
        }
    }

    /** The original of the translated chapter [code]. */
    suspend fun source(code: String): DataResult<TranslationSource> = calls.call(
        ChapterTranslationSourceRpc.NAME,
        ChapterTranslationSourceRpc.Args(code),
        ChapterTranslationSourceRpc.Args.serializer(),
        TranslationSource.serializer().nullable,
    ).foundOrNot()

    /** Asks for one change; no answer counts as not done. */
    private suspend fun <A> change(name: String, args: A, shape: KSerializer<A>): LanguageAnswer =
        when (val answer = calls.call(name, args, shape, LanguageOutcome.serializer())) {
            is DataResult.Failure -> LanguageAnswer.Failed
            is DataResult.Success -> answer.value.toAnswer()
        }
}

/** These functions answer null for a story or a chapter that isn't the member's. */
private fun <T : Any> DataResult<T?>.foundOrNot(): DataResult<T> = when (this) {
    is DataResult.Failure -> this
    is DataResult.Success -> value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
}
