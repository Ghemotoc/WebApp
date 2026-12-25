/*
 * The legal pages (S1-E16-22; on the website src/features/legal/, story S1-E14-01).
 * Who calls it: Settings › Legal and the links to a legal page, through GhemotocBackend.legal.
 * What it calls next: legal_document_versions, of which anyone may read the live versions. The
 * version, the date and the words always come from there, never from the app.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/** The documents, in the order of the website's Legal centre. */
val legalSlugs: List<String> = listOf("terms", "privacy", "guidelines", "contact", "accessibility")

private const val TABLE = "legal_document_versions"
private const val LIST_COLUMNS = "version_label, language, title, published_at, legal_documents!inner(slug)"
private const val PAGE_COLUMNS = "version_label, language, title, body_markdown, published_at, legal_documents!inner(slug)"
private const val SLUG_COLUMN = "legal_documents.slug"

/** Shown when a document isn't in the reader's language yet: the texts are written in English first. */
private const val FALLBACK_LANGUAGE = "en"

/**
 * One version of a document in one language.
 *
 * @property version such as "1.1".
 * @property body the text in Markdown; empty in the list.
 * @property publishedAt ISO 8601.
 */
data class LegalVersion(
    val slug: String,
    val version: String,
    val language: String,
    val title: String,
    val publishedAt: String,
    val body: String = "",
)

/** The name of the document a version belongs to. */
@Serializable
private data class DocumentName(val slug: String)

/** A row as the table gives it. */
@Serializable
private data class VersionRow(
    @SerialName("version_label") val versionLabel: String,
    val language: String,
    val title: String,
    @SerialName("body_markdown") val bodyMarkdown: String = "",
    @SerialName("published_at") val publishedAt: String,
    @SerialName("legal_documents") val document: DocumentName,
) {
    fun toVersion() = LegalVersion(document.slug, versionLabel, language, title, publishedAt, bodyMarkdown)
}

/** Reads the legal pages. */
class LegalRepository internal constructor(private val tables: TableReads) {
    /** The live version of every document, in [language] where there is one. */
    suspend fun documents(language: String): DataResult<List<LegalVersion>> =
        tables.rows(TABLE, LIST_COLUMNS, VersionRow.serializer()).map { rows ->
            val versions = rows.map { it.toVersion() }.groupBy { it.slug }
            legalSlugs.mapNotNull { slug -> versions[slug]?.let { liveVersion(it, language) } }
        }

    /** The live version of [slug] in each language it exists in. */
    suspend fun document(slug: String): DataResult<List<LegalVersion>> {
        val answer = tables.rowsWhere(TABLE, PAGE_COLUMNS, SLUG_COLUMN, slug, VersionRow.serializer())
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> {
                val live = newest(answer.value.map { it.toVersion() })
                if (live.isEmpty()) DataResult.Failure(DataProblem.NotFound) else DataResult.Success(live)
            }
        }
    }
}

/** The texts of the newest version; every language of a version shares its moment. */
private fun newest(versions: List<LegalVersion>): List<LegalVersion> {
    val label = versions.maxByOrNull { it.publishedAt }?.version ?: return emptyList()
    return versions.filter { it.version == label }
}

/** The newest version in [language], else in English, else in whatever language it has. */
fun liveVersion(versions: List<LegalVersion>, language: String): LegalVersion? {
    val live = newest(versions)
    return live.firstOrNull { it.language == language }
        ?: live.firstOrNull { it.language == FALLBACK_LANGUAGE }
        ?: live.firstOrNull()
}
