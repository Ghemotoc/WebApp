/*
 * The tags of a story: the rules for one, and the list to suggest from (S1-E16-35; the website's
 * src/features/writing/lib/tags.ts).
 * Who calls it: the tag field of a new story and of Story settings.
 * What it calls next: TableReads for the approved tags. normalise_tag() in the database applies the
 * same rule when it saves, so the form and the saved story agree.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/** The most tags on one story, and the most letters in one (S1-E3-01). */
const val MOST_TAGS: Int = 10
const val LONGEST_TAG: Int = 40

private val spaces = Regex("\\s+")
private val betweenTags = Regex("[,\\n]")

/** A tag as it shows: one space between words and the right Romanian letters; capitals stay. */
fun tidyTag(typed: String): String = typed.trim().replace(spaces, " ").withCommaLetters()

/** The one form every look-alike of a tag shares. */
internal fun sameTagKey(tag: String): String = tidyTag(tag).inPlainLetters()

/** True when [first] and [second] are the same tag for the database. */
fun isSameTag(first: String, second: String): Boolean = sameTagKey(first) == sameTagKey(second)

/**
 * The tags with the ones in [typed] added: several, when commas or new lines stand between them.
 * An empty one, one that is too long, a look-alike and one more than [MOST_TAGS] are left out.
 */
fun List<String>.withTags(typed: String): List<String> =
    typed.split(betweenTags).fold(this) { tags, one ->
        val key = sameTagKey(one)
        val isTaken = tags.any { sameTagKey(it) == key }
        if (key.isEmpty() || key.length > LONGEST_TAG || isTaken || tags.size >= MOST_TAGS) tags else tags + tidyTag(one)
    }

/** True when a tag typed now would be too long. */
fun hasLongTag(typed: String): Boolean = typed.split(betweenTags).any { sameTagKey(it).length > LONGEST_TAG }

/** A tag's name in one more language. */
@Serializable
data class TagNameRow(@SerialName("language_code") val languageCode: String, val name: String)

/** A tag people already use. @property isRecommended true for the ones staff suggest. */
@Serializable
data class KnownTag(
    val name: String,
    @SerialName("is_recommended") val isRecommended: Boolean = false,
    @SerialName("tag_names") private val names: List<TagNameRow> = emptyList(),
) {
    /** Its name in [language], or the name it was made with. */
    fun nameIn(language: String): String = names.firstOrNull { it.languageCode == language }?.name ?: name
}

/** Reads the tags people already use. */
class TagsRepository(private val tables: TableReads) {
    /** The approved tags, by name. */
    suspend fun known(): DataResult<List<KnownTag>> =
        tables.rowsWhere("tags", "name,is_recommended,tag_names(language_code,name)", "status", "approved", KnownTag.serializer())
            .map { tags -> tags.sortedBy { it.name } }
}
