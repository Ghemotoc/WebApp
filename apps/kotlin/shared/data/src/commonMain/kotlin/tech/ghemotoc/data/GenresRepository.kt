/*
 * The bookshop genres, for the name of a genre's page and the cookbook genres in Browse (S1-E16-26).
 * Who calls it: BrowseRepository and StoryListViewModel in :shared:ui, through GhemotocBackend.genres.
 * What it calls next: TableReads for the genres table, which anyone may read.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

private const val ROMANIAN = "ro"

/** One genre. @property slug the database's name for it. */
@Serializable
data class Genre(
    val slug: String,
    @SerialName("name_en") private val nameEn: String,
    @SerialName("name_ro") private val nameRo: String,
    private val names: Map<String, String> = emptyMap(),
) {
    /** Its name in [language]; English for a language it has no name in yet, as on the website. */
    fun nameIn(language: String): String = if (language == ROMANIAN) nameRo else names[language] ?: nameEn
}

/** Reads the genres. */
class GenresRepository(private val tables: TableReads) {
    /** Every genre, in no order. */
    suspend fun all(): DataResult<List<Genre>> = tables.rows("genres", "slug,name_en,name_ro,names", Genre.serializer())
}
