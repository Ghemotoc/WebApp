/*
 * The earlier versions of a chapter (S1-E16-40; stories S1-E3-02 and NEWLOOK-7b,
 * src/features/writing/api/chapterHistory.ts on the website).
 * Who calls it: the History pages, through GhemotocBackend.chapterHistory; ChapterSaver to bring a
 * version back, because it alone knows which version the open words were written on.
 * What it calls next: my_chapter_versions() and restore_chapter_version(), and the member's own
 * rows of chapter_revisions for the words of one version.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import tech.ghemotoc.core.database.MyChapterVersionsRpc
import tech.ghemotoc.core.database.RestoreChapterVersionRpc

/** What a version of a chapter was kept for. */
enum class VersionReason { Autosave, Published, Edited, Restored }

/** One earlier version, without its words. @property createdAt when it was kept, as the database sends it. */
@Serializable
data class ChapterVersion(
    val id: String,
    @SerialName("created_at") val createdAt: String,
    @SerialName("reason") private val storedReason: String = "",
    @SerialName("word_count") val wordCount: Int = 0,
) {
    /** Why it was kept; a reason this app doesn't know reads as an autosave. */
    val reason: VersionReason
        get() = when (storedReason) {
            "published" -> VersionReason.Published
            "edited" -> VersionReason.Edited
            "restored" -> VersionReason.Restored
            else -> VersionReason.Autosave
        }
}

@Serializable
private data class VersionsAnswer(val outcome: String, val versions: List<ChapterVersion> = emptyList())

@Serializable
private data class VersionWordsRow(val title: String? = null, val body: String? = null)

@Serializable
private data class RestoreRow(
    val status: String,
    val version: Int = 0,
    val body: String? = null,
    @SerialName("layout_fields") val fields: JsonElement? = null,
)

/** What became of bringing a version back. */
sealed interface RestoreAnswer {
    /**
     * The draft has its words again.
     *
     * @property version the draft's new version.
     * @property body what the draft holds now.
     * @property fields the fields of a recipe or a how-to; null for another layout.
     */
    data class Restored(val version: Int, val body: String, val fields: JsonObject? = null) : RestoreAnswer

    /** Another device saved the chapter meanwhile. */
    data object Conflict : RestoreAnswer

    /** This account can't write now. */
    data object NotActive : RestoreAnswer

    /** The version is older than what is kept, or the chapter is gone. */
    data object NotFound : RestoreAnswer

    /** A recipe or a guide whose version has no fields. */
    data object NoFields : RestoreAnswer

    /** The words on screen aren't in the account yet, so nothing was changed. */
    data object NotSaved : RestoreAnswer

    /** No answer: try again. */
    data object Failed : RestoreAnswer
}

/** Reads the earlier versions of the member's own chapters and brings one back. */
class ChapterHistoryRepository(private val calls: DatabaseCalls, private val tables: TableReads) {
    /** The versions of chapter [code], the newest first. */
    suspend fun versions(code: String): DataResult<List<ChapterVersion>> {
        val answer = calls.call(
            MyChapterVersionsRpc.NAME,
            MyChapterVersionsRpc.Args(code),
            MyChapterVersionsRpc.Args.serializer(),
            VersionsAnswer.serializer(),
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success ->
                if (answer.value.outcome == "ok") DataResult.Success(answer.value.versions) else DataResult.Failure(DataProblem.NotFound)
        }
    }

    /** The title and the text of version [id]; NotFound once it is no longer kept. */
    suspend fun words(id: String): DataResult<ChapterWords> =
        when (val rows = tables.rowsWhere("chapter_revisions", "title,body", "id", id, VersionWordsRow.serializer())) {
            is DataResult.Failure -> rows
            is DataResult.Success -> rows.value.firstOrNull()
                ?.let { DataResult.Success(ChapterWords(it.title.orEmpty(), it.body.orEmpty())) }
                ?: DataResult.Failure(DataProblem.NotFound)
        }

    /**
     * Puts version [id] back in the draft, unless another device saved after [expectedVersion].
     * @param layout the chapter's layout, which says how to read its fields.
     */
    internal suspend fun restore(id: String, expectedVersion: Int, layout: String): RestoreAnswer {
        val answer = calls.call(
            RestoreChapterVersionRpc.NAME,
            RestoreChapterVersionRpc.Args(expectedVersion.toDouble(), id),
            RestoreChapterVersionRpc.Args.serializer(),
            RestoreRow.serializer(),
        )
        val row = (answer as? DataResult.Success)?.value ?: return RestoreAnswer.Failed
        return when (row.status) {
            "saved" -> RestoreAnswer.Restored(row.version, row.body.orEmpty(), readStoredFields(layout, row.fields).fields)
            "conflict" -> RestoreAnswer.Conflict
            "not_active" -> RestoreAnswer.NotActive
            "not_found" -> RestoreAnswer.NotFound
            "no_boxes" -> RestoreAnswer.NoFields
            else -> RestoreAnswer.Failed
        }
    }
}
