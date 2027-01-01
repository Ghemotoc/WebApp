/*
 * The member's own stories, drafts and chapters (S1-E16-13; stories S1-E3-01, S1-E3-02a and S1-E3-07
 * on the website, src/features/writing/api/).
 * Who calls it: the Write tab, a story's chapters and ChapterSaver, through GhemotocBackend.writing.
 * What it calls next: the member's own rows of stories and chapters (row-level security gives nobody
 * else's), create_chapter(), save_chapter_draft() and save_chapter_layout_fields(), which hold every
 * rule about a chapter's text and a recipe's fields.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.core.database.CreateChapterRpc
import tech.ghemotoc.core.database.KeepUnpickedChapterVersionRpc
import tech.ghemotoc.core.database.SaveChapterDraftRpc
import tech.ghemotoc.core.database.SaveChapterLayoutFieldsRpc
import tech.ghemotoc.core.database.StoryRating

/** The columns of a chapter that lists show; never its text, which can be long. */
private const val LISTED_CHAPTER =
    "code,position,kind,layout,draft_title,published_title,own_rating,status,word_count,draft_saved_at,updated_at,first_published_at,unpublished_at,deleted_at"

/** A story's columns, with its chapters inside. */
private const val STORY_COLUMNS =
    "slug,title,completion_status,created_at,deleted_at,edition_of_story_id,categories(slug),chapters($LISTED_CHAPTER)"

/** A chapter's columns for the editor. */
private const val EDITOR_COLUMNS =
    "id,code,position,kind,layout,show_line_numbers,poem_alignment,status,draft_title,draft_body,draft_layout_fields,draft_version,draft_saved_at," +
        "deleted_at,stories!inner(slug,title,edition_of_story_id,play_cast,categories(slug),chapters(position,kind,deleted_at))"

/** The category whose chapters can be recipes and how-tos, and the switch for them (COOK-1). */
private const val RECIPE_CATEGORY = "nonfiction_essays"
private const val RECIPE_FLAG = "recipe_templates"

/** What a chapter's status is called in the database. */
private const val DRAFT = "draft"
private const val PUBLISHED = "published"
private const val SCHEDULED = "scheduled"

/** Where a chapter stands. */
enum class ChapterStage { Draft, Scheduled, Published, Unpublished }

/** Where a chapter with this [status] stands; one that was out before counts as unpublished. */
internal fun chapterStageOf(status: String, unpublishedAt: String?): ChapterStage = when {
    status == PUBLISHED -> ChapterStage.Published
    status == SCHEDULED -> ChapterStage.Scheduled
    unpublishedAt != null -> ChapterStage.Unpublished
    else -> ChapterStage.Draft
}

/** One of the member's chapters, as lists show it. @property ownRating its own rating, or null for the book's. */
@Serializable
data class MyChapter(
    val code: String,
    val position: Int = 0,
    val kind: String = "chapter",
    val layout: String = "prose",
    @SerialName("draft_title") private val draftTitle: String? = null,
    @SerialName("published_title") private val publishedTitle: String? = null,
    @SerialName("own_rating") val ownRating: StoryRating? = null,
    private val status: String = DRAFT,
    @SerialName("word_count") val wordCount: Int = 0,
    @SerialName("draft_saved_at") private val draftSavedAt: String? = null,
    @SerialName("updated_at") private val updatedAt: String? = null,
    @SerialName("first_published_at") val publishedAt: String? = null,
    @SerialName("unpublished_at") private val unpublishedAt: String? = null,
    @SerialName("deleted_at") internal val deletedAt: String? = null,
) {
    /** The title the writer gave it last; empty when it has none. */
    val title: String get() = draftTitle?.takeIf { it.isNotBlank() } ?: publishedTitle.orEmpty()

    /** When its text was last saved (ISO 8601); a chapter never typed in counts from its making. */
    val editedAt: String? get() = draftSavedAt ?: updatedAt

    /** Where it stands. */
    val stage: ChapterStage get() = chapterStageOf(status, unpublishedAt)
}

/** One of the member's stories. @property chapters in reading order, without deleted ones. */
data class MyStory(
    val slug: String,
    val title: String,
    val categorySlug: String?,
    val isCompleted: Boolean,
    val chapters: List<MyChapter>,
    private val createdAt: String,
) {
    /** When the writer last worked on it, for the order of the list. */
    val editedAt: String get() = chapters.mapNotNull { it.editedAt }.maxOrNull() ?: createdAt

    /** The chapter being drafted: the draft saved last, or null when nothing waits. */
    val latestDraft: MyChapter?
        get() = chapters.filter { it.stage == ChapterStage.Draft }.maxByOrNull { it.editedAt.orEmpty() }

    /** The number of [chapter] among the chapters of its kind. */
    fun numberOf(chapter: MyChapter): Int = chapters.count { it.kind == chapter.kind && it.position < chapter.position } + 1
}

/** A deleted story that can still come back. @property deletedAt when it was deleted (ISO 8601). */
data class DeletedStory(val slug: String, val title: String, val deletedAt: String)

/** What the Write page lists. @property deleted the last one deleted first. */
data class MyWriting(val stories: List<MyStory>, val deleted: List<DeletedStory> = emptyList())

/** A story as the database sends it. */
@Serializable
private data class StoryRow(
    val slug: String,
    val title: String,
    @SerialName("completion_status") val completionStatus: String? = null,
    @SerialName("created_at") val createdAt: String = "",
    @SerialName("deleted_at") val deletedAt: String? = null,
    @SerialName("edition_of_story_id") val editionOf: String? = null,
    val categories: CategoryRow? = null,
    val chapters: List<MyChapter> = emptyList(),
) {
    fun toStory() = MyStory(
        slug = slug,
        title = title,
        categorySlug = categories?.slug,
        isCompleted = completionStatus == "completed",
        chapters = chapters.filter { it.deletedAt == null }.sortedBy { it.position },
        createdAt = createdAt,
    )
}

/** A story's category. */
@Serializable
private data class CategoryRow(val slug: String)

/**
 * What a writer types: the title and the text, in the Markdown the website stores.
 *
 * @property fields a recipe's or a how-to's fields (fieldsOf()), whose words [body] writes out; null
 *   for the other layouts.
 */
@Serializable
data class ChapterWords(val title: String = "", val body: String = "", val fields: JsonObject? = null) {
    /**
     * The same words as the database keeps them: the title on one line, and the Romanian letters
     * with a comma below (CLAUDE.md rule 4), so two texts can be compared.
     */
    fun asStored() = ChapterWords(
        title.trim().replace(Regex("\\s+"), " ").withCommaLetters(),
        body.withCommaLetters(),
        fields?.withCommaLetters(),
    )

    /** True when the title and the text are the same, whatever the fields hold. */
    internal fun hasTextOf(other: ChapterWords?): Boolean = title == other?.title && body == other.body
}

/** Cedilla letters from old keyboards become the right Romanian ones. */
internal fun String.withCommaLetters(): String =
    replace('\u015F', '\u0219').replace('\u015E', '\u0218').replace('\u0163', '\u021B').replace('\u0162', '\u021A')

/** The same for every text in a recipe's fields. */
private fun JsonObject.withCommaLetters(): JsonObject = commaLettersIn(this) as JsonObject

private fun commaLettersIn(value: JsonElement): JsonElement = when (value) {
    is JsonObject -> JsonObject(value.mapValues { commaLettersIn(it.value) })
    is JsonArray -> JsonArray(value.map { commaLettersIn(it) })
    is JsonPrimitive -> if (value.isString) JsonPrimitive(value.content.withCommaLetters()) else value
}

/**
 * What the editor shows about a chapter besides its words.
 *
 * @property number its number among the chapters of its kind: a prologue in front doesn't make
 *   chapter 1 the second one.
 * @property id its row, the folder its pictures go in; empty in a text kept by an older version of
 *   the app.
 * @property hasLineNumbers readers of a poem see a number at every fifth line.
 * @property poemAlignment [POEM_LEFT] or [POEM_CENTRED].
 * @property isTranslation its kind follows the original's.
 * @property cast the characters of the play, in the writer's order.
 * @property categorySlug the story's category: only one of them offers recipes and how-tos.
 * @property needsWebsite its fields hold something this version of the app doesn't know, so the app
 *   must not save them.
 */
@Serializable
data class ChapterPlace(
    val code: String,
    val storySlug: String,
    val storyTitle: String,
    val position: Int,
    val kind: String = "chapter",
    val layout: String = "prose",
    val isPublished: Boolean = false,
    val number: Int = position,
    val id: String = "",
    val hasLineNumbers: Boolean = false,
    val poemAlignment: String = POEM_LEFT,
    val isTranslation: Boolean = false,
    val cast: List<CastMember> = emptyList(),
    val categorySlug: String? = null,
    val needsWebsite: Boolean = false,
)

/** A chapter as the account holds it. @property version goes up with each save. */
data class SavedChapter(val place: ChapterPlace, val words: ChapterWords, val version: Int, val savedAt: String?)

/** A chapter's row for the editor. */
@Serializable
private data class EditorRow(
    val id: String = "",
    val code: String,
    val position: Int = 0,
    val kind: String = "chapter",
    val layout: String = "prose",
    @SerialName("show_line_numbers") val hasLineNumbers: Boolean = false,
    @SerialName("poem_alignment") val poemAlignment: String = POEM_LEFT,
    val status: String = DRAFT,
    @SerialName("draft_title") val title: String? = null,
    @SerialName("draft_body") val body: String? = null,
    @SerialName("draft_layout_fields") val fields: JsonElement? = null,
    @SerialName("draft_version") val version: Int = 0,
    @SerialName("draft_saved_at") val savedAt: String? = null,
    @SerialName("deleted_at") val deletedAt: String? = null,
    val stories: StoryName,
) {
    fun toChapter() = toChapter(readStoredFields(layout, fields))

    private fun toChapter(stored: StoredFields) = SavedChapter(
        place = ChapterPlace(
            code,
            stories.slug,
            stories.title,
            position,
            kind,
            layout,
            isPublished = status == PUBLISHED,
            number = stories.chapters.count { it.deletedAt == null && it.kind == kind && it.position < position } + 1,
            id = id,
            hasLineNumbers = hasLineNumbers,
            poemAlignment = poemAlignment,
            isTranslation = stories.editionOf != null,
            cast = castFrom(stories.playCast),
            categorySlug = stories.categories?.slug,
            needsWebsite = !stored.isReadable,
        ),
        words = ChapterWords(title.orEmpty(), body.orEmpty(), stored.fields),
        version = version,
        savedAt = savedAt,
    )
}

/** A chapter's fields alone. */
@Serializable
private data class FieldsRow(@SerialName("draft_layout_fields") val fields: JsonElement? = null)

/** The story a chapter belongs to. */
@Serializable
private data class StoryName(
    val slug: String,
    val title: String,
    @SerialName("edition_of_story_id") val editionOf: String? = null,
    @SerialName("play_cast") val playCast: JsonElement? = null,
    val categories: CategoryRow? = null,
    val chapters: List<ChapterSpot> = emptyList(),
)

/** Writes a play's cast. */
internal val CastMembers = ListSerializer(CastMember.serializer())

/** The characters in a stored cast; an entry that isn't one is left out, so the editor still opens. */
fun castFrom(stored: JsonElement?): List<CastMember> =
    (stored as? JsonArray).orEmpty().mapNotNull { entry ->
        readOrNull { DataJson.decodeFromJsonElement(CastMember.serializer(), entry) }
    }

/** One chapter beside the one being edited, for counting. */
@Serializable
private data class ChapterSpot(
    val position: Int = 0,
    val kind: String = "chapter",
    @SerialName("deleted_at") val deletedAt: String? = null,
)

/** What the database did with a save. */
sealed interface SaveAnswer {
    /** Saved as [version]. */
    data class Saved(val version: Int, val wordCount: Int) : SaveAnswer

    /** Another device saved [version] first, so nothing changed. */
    data class Conflict(val version: Int) : SaveAnswer

    /** This account can't write now. */
    data object NotActive : SaveAnswer

    /** The chapter is deleted, or belongs to someone else. */
    data object Gone : SaveAnswer
}

/** save_chapter_draft()'s answer. */
@Serializable
private data class SaveRow(val status: String, val version: Int = 0, @SerialName("word_count") val wordCount: Int = 0) {
    fun toAnswer(): SaveAnswer = when (status) {
        "saved" -> SaveAnswer.Saved(version, wordCount)
        "conflict" -> SaveAnswer.Conflict(version)
        // The layout was changed on another device: the writer picks, as after any other change there.
        "wrong_layout" -> SaveAnswer.Conflict(version)
        "not_active" -> SaveAnswer.NotActive
        else -> SaveAnswer.Gone
    }
}

/** The answers of keep_unpicked_chapter_version() after which a pick may go on (S1-E3-16). */
private val safeInHistory = setOf("kept", "already_kept", "nothing_to_keep")

/** keep_unpicked_chapter_version()'s answer. */
@Serializable
private data class KeepRow(val status: String)

/** create_chapter()'s answer. */
@Serializable
private data class NewChapterRow(val outcome: String, val code: String? = null)

/** Reads and saves the member's own writing. */
class WritingRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /**
     * The member's stories, the one worked on last first, and the deleted ones that can still come
     * back. A story's other languages open from its Languages page; a deleted one can come back
     * from here, unless it went together with its story (S1-E16-40).
     */
    suspend fun everything(): DataResult<MyWriting> =
        tables.rows("stories", STORY_COLUMNS, StoryRow.serializer()).map { rows ->
            val (deletedRows, kept) = rows.filter { it.editionOf == null || it.deletedAt != null }.partition { it.deletedAt != null }
            val storiesDeletedAt = deletedRows.filter { it.editionOf == null }.mapTo(mutableSetOf()) { it.deletedAt }
            val deleted = deletedRows.filter { it.editionOf == null || it.deletedAt !in storiesDeletedAt }
            MyWriting(
                stories = kept.map { it.toStory() }.sortedByDescending { it.editedAt },
                deleted = deleted.map { DeletedStory(it.slug, it.title, it.deletedAt.orEmpty()) }
                    .sortedByDescending { it.deletedAt },
            )
        }

    /** The member's stories without the deleted ones. */
    suspend fun stories(): DataResult<List<MyStory>> = everything().map { it.stories }

    /** One of the member's chapters with its text; NotFound for a deleted or unknown one. */
    suspend fun chapter(code: String): DataResult<SavedChapter> =
        when (val rows = tables.rowsWhere("chapters", EDITOR_COLUMNS, "code", code, EditorRow.serializer())) {
            is DataResult.Failure -> rows
            is DataResult.Success -> {
                val row = rows.value.firstOrNull { it.deletedAt == null }
                if (row == null) DataResult.Failure(DataProblem.NotFound) else DataResult.Success(row.toChapter())
            }
        }

    /**
     * Adds an empty chapter after the story's last one.
     * @return its code; NotAllowed when this account can't write now.
     */
    suspend fun createChapter(storySlug: String): DataResult<String> {
        val answer = calls.call(
            CreateChapterRpc.NAME,
            CreateChapterRpc.Args(storySlug),
            CreateChapterRpc.Args.serializer(),
            NewChapterRow.serializer(),
        )
        if (answer is DataResult.Failure) return answer
        val row = (answer as DataResult.Success).value
        return when {
            row.code != null -> DataResult.Success(row.code)
            row.outcome == "not_active" -> DataResult.Failure(DataProblem.NotAllowed)
            else -> DataResult.Failure(DataProblem.NotFound)
        }
    }

    /**
     * Saves a draft, unless another device saved after [expectedVersion].
     * Refused means a rule of the text was broken (length, a link, a picture without words).
     */
    suspend fun saveDraft(code: String, words: ChapterWords, expectedVersion: Int): DataResult<SaveAnswer> =
        calls.call(
            SaveChapterDraftRpc.NAME,
            SaveChapterDraftRpc.Args(words.body, code, expectedVersion.toDouble(), words.title),
            SaveChapterDraftRpc.Args.serializer(),
            SaveRow.serializer(),
        ).map { it.toAnswer() }

    /**
     * Saves the fields of a recipe or a how-to, unless another device saved after [expectedVersion].
     * They follow the text that writes them out (saveDraft()), and count as a save of their own.
     */
    suspend fun saveFields(code: String, fields: JsonObject, expectedVersion: Int): DataResult<SaveAnswer> =
        calls.call(
            SaveChapterLayoutFieldsRpc.NAME,
            SaveChapterLayoutFieldsRpc.Args(code, expectedVersion.toDouble(), fields),
            SaveChapterLayoutFieldsRpc.Args.serializer(),
            SaveRow.serializer(),
        ).map { it.toAnswer() }

    /** The fields chapter [code] keeps for [layout], which can be another layout than it has now. */
    internal suspend fun fieldsFor(code: String, layout: String): DataResult<StoredFields> =
        tables.rowsWhere("chapters", "draft_layout_fields", "code", code, FieldsRow.serializer())
            .map { rows -> readStoredFields(layout, rows.firstOrNull()?.fields) }

    /**
     * Whether a chapter of a story in [categorySlug] can become a recipe or a how-to. The database
     * asks the same (set_chapter_layout()).
     */
    suspend fun offersRecipes(categorySlug: String?): Boolean {
        if (categorySlug != RECIPE_CATEGORY) return false
        val flags = tables.rowsWhere("feature_flags", "key,is_enabled", "key", RECIPE_FLAG, FlagRow.serializer())
        return (flags as? DataResult.Success)?.value?.any { it.isEnabled } == true
    }

    /**
     * Puts the text the writer didn't pick in the chapter's History, before the pick is applied
     * (S1-E3-16).
     *
     * @param unpicked this device's words, or null when the text in the account is the one that loses.
     * @return true when it is safe there, so the pick may go on.
     */
    suspend fun keepUnpicked(code: String, unpicked: ChapterWords?): Boolean {
        val answer = calls.call(
            KeepUnpickedChapterVersionRpc.NAME,
            KeepUnpickedChapterVersionRpc.Args(code, unpicked?.body, unpicked?.fields, unpicked?.title),
            KeepUnpickedChapterVersionRpc.Args.serializer(),
            KeepRow.serializer(),
        )
        return answer is DataResult.Success && answer.value.status in safeInHistory
    }
}
