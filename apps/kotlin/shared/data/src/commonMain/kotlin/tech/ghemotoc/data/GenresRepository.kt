/*
 * The bookshop genres, for the name of a genre's page, the cookbook genres in Browse (S1-E16-26)
 * and the Genres field of a story (S1-E16-96).
 * Who calls it: BrowseRepository and StoryListViewModel in :shared:ui, and the new story form and
 * Story settings, through GhemotocBackend.genres. StoryGenres.kt has the rules of the field.
 * What it calls next: TableReads for the genres table, which anyone may read.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.StoryRating

private const val ROMANIAN = "ro"

/**
 * One genre.
 *
 * @property slug the database's name for it.
 * @property minimumRating the youngest rating a story with this genre may have (rule 18).
 */
@Serializable
data class Genre(
    val slug: String,
    @SerialName("name_en") private val nameEn: String,
    @SerialName("name_ro") private val nameRo: String,
    private val names: Map<String, String> = emptyMap(),
    private val position: Double = 0.0,
    @SerialName("minimum_rating") val minimumRating: StoryRating = StoryRating.ALL_AGES,
) {
    /** Its name in [language]; English for a language it has no name in yet, as on the website. */
    fun nameIn(language: String): String = if (language == ROMANIAN) nameRo else names[language] ?: nameEn

    internal companion object {
        /** The order of the bookshop shelves, as the website lists them. */
        val inOrder: Comparator<Genre> = compareBy { it.position }
    }
}

/** Reads the genres. */
class GenresRepository(private val tables: TableReads) {
    /** Every genre this member may read, in the list's order; the database hides 18+ ones from others. */
    suspend fun all(): DataResult<List<Genre>> =
        tables.rows("genres", "slug,name_en,name_ro,names,position,minimum_rating", Genre.serializer())
            .map { it.sortedWith(Genre.inOrder) }
}
