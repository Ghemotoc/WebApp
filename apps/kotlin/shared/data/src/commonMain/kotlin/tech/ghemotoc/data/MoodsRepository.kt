/*
 * The moods a writer can put on a story, for the Mood filter in Search (S1-E5-16, APPS-MOOD-1).
 * Who calls it: SearchLoader in :shared:ui, through GhemotocBackend.moods.
 * What it calls next: TableReads for the moods table, which anyone may read.
 *
 * Like the website's search, it reads the whole short list and not story_list_moods(), the moods in
 * use: that one goes through every story, and searching has to stay fast.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

private const val ROMANIAN = "ro"

/** One mood. @property slug the database's name for it. */
@Serializable
data class Mood(
    val slug: String,
    @SerialName("name_en") private val nameEn: String,
    @SerialName("name_ro") private val nameRo: String,
    private val position: Double,
    private val names: Map<String, String> = emptyMap(),
) {
    /** Its name in [language]; English for a language it has no name in yet, as on the website. */
    fun nameIn(language: String): String = if (language == ROMANIAN) nameRo else names[language] ?: nameEn

    internal companion object {
        /** The order staff gave the moods. */
        val inOrder: Comparator<Mood> = compareBy { it.position }
    }
}

/** Reads the moods. */
class MoodsRepository(private val tables: TableReads) {
    /** Every mood, in the list's order. */
    suspend fun all(): DataResult<List<Mood>> =
        tables.rows("moods", "slug,name_en,name_ro,position,names", Mood.serializer()).map { it.sortedWith(Mood.inOrder) }
}
