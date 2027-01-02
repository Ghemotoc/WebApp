/*
 * Reads the names for characters (S1-E16-83; the website's src/features/names/api/characterNames.ts
 * and src/lib/characterNames.ts).
 * Who calls it: the pages in :shared:ui, folder names.
 * What it calls next: four database functions that visitors may ask too. The database picks the
 * random names, sorts each list by the alphabet of its language and says which languages have names.
 *
 * Nothing about the reader or the names they look at is kept. The word of a search goes in the
 * request's body only: never put it in a route, a saved state or a log (LEGAL and PRIVACY, 31 Dec 2026).
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.CharacterNamesListRpc
import tech.ghemotoc.core.database.CharacterNamesPageRpc
import tech.ghemotoc.core.database.RandomCharacterNamesRpc
import tech.ghemotoc.core.database.SearchCharacterNamesRpc

/** The longest word the search reads, as on the website. */
const val LONGEST_NAME_SEARCH: Int = 60

/** First names or last names; a page never shows both (LEGAL). @property key the database's word. */
enum class NamesKind(val key: String) {
    First("first"),
    Last("last"),
    ;

    companion object {
        /** The kind called [key], or null for any other word. */
        fun named(key: String): NamesKind? = entries.firstOrNull { it.key == key }
    }
}

/**
 * A language with names, worded in the app's language. The words are missing for the names without a
 * known language.
 *
 * @property slug its name in an address, such as "swedish".
 * @property code for how a screen reader says a name; null when the language has none.
 * @property label "Swedish"; @property firstOne "Swedish first name"; @property firstMany "Swedish
 * first names"; @property lastOne and @property lastMany the same for last names.
 */
@Serializable
data class NameLanguage(
    val slug: String,
    val code: String? = null,
    val label: String? = null,
    @SerialName("first_one") val firstOne: String? = null,
    @SerialName("first_many") val firstMany: String? = null,
    @SerialName("last_one") val lastOne: String? = null,
    @SerialName("last_many") val lastMany: String? = null,
) {
    /** "Swedish first name" or "Swedish last name". */
    fun one(kind: NamesKind): String? = if (kind == NamesKind.Last) lastOne else firstOne

    /** "Swedish first names" or "Swedish last names". */
    fun many(kind: NamesKind): String? = if (kind == NamesKind.Last) lastMany else firstMany
}

/**
 * A language to choose from.
 *
 * @property label null for the names without a known language ("We're not sure").
 * @property letters the letters that have a list each, as the addresses write them; empty for a
 *   language with one list.
 */
@Serializable
data class ListedLanguage(
    val slug: String,
    val code: String? = null,
    val label: String? = null,
    val letters: List<String> = emptyList(),
)

/**
 * One name.
 *
 * @property meaning null while nobody has found it yet.
 * @property meaningLanguage the language the meaning is written in: English without a translation.
 * @property isUncertain true when the sources disagree about where the name comes from.
 * @property languages where it is used, two at most; empty in the list of one language.
 */
@Serializable
data class CharacterName(
    val name: String,
    val meaning: String? = null,
    @SerialName("meaning_language") val meaningLanguage: String = "en",
    @SerialName("is_uncertain") val isUncertain: Boolean = false,
    val languages: List<NameLanguage> = emptyList(),
) {
    /** The language a screen reader says the name in: the one it is used in, when there is only one. */
    val spokenLanguage: String? get() = languages.singleOrNull()?.code
}

/** A part of a letter's list. @property startsWith the first letters of its first name, such as "Ta". */
@Serializable
data class NamesPart(val page: Int, @SerialName("starts_with") val startsWith: String = "")

/**
 * The names with one letter, 200 at most in a part.
 *
 * @property letter as an address writes it ("t", "a-ring"); empty for a language with one list.
 * @property names missing on a language's own page when the language has letters.
 */
@Serializable
data class NamesList(
    val language: NameLanguage,
    val letters: List<String> = emptyList(),
    val letter: String = "",
    val page: Int = 1,
    val pages: List<NamesPart> = emptyList(),
    val names: List<CharacterName> = emptyList(),
    @SerialName("has_meanings") val hasMeanings: Boolean = false,
)

/**
 * The page of every language, or of one.
 *
 * @property language the one that is picked, or null for any.
 * @property hasLastNames false until the last names have pages; nothing leads to them then.
 * @property hasOtherKind whether the picked language has names of the other kind too.
 * @property card the name on the large card; @property names ten more by chance.
 * @property list the letters of the picked language, or its one list.
 * @property hasMeanings whether any name here has a meaning.
 */
@Serializable
data class NamesPage(
    val language: NameLanguage? = null,
    val languages: List<ListedLanguage> = emptyList(),
    @SerialName("has_last_names") val hasLastNames: Boolean = false,
    @SerialName("has_other_kind") val hasOtherKind: Boolean = false,
    val card: CharacterName,
    val names: List<CharacterName> = emptyList(),
    val list: NamesList? = null,
    @SerialName("has_meanings") val hasMeanings: Boolean = false,
)

/** What a search by meaning found. @property isSpelling true when no name means the word and these are only spelled almost like it. */
@Serializable
data class FoundNames(val names: List<CharacterName> = emptyList(), @SerialName("is_spelling") val isSpelling: Boolean = false)

/** Which names to pick from. @property languageSlug null for any language; @property letter null for any letter. */
data class NamesWish(val kind: NamesKind, val languageSlug: String? = null, val letter: String? = null)

/** Reads the names. @param language the app's language, for the words and the meanings. */
class CharacterNamesRepository(private val calls: DatabaseCalls, private val language: String) {
    /** The page of a language, or of every language. @return null when there is none. */
    suspend fun page(kind: NamesKind, languageSlug: String?): DataResult<NamesPage?> = calls.call(
        CharacterNamesPageRpc.NAME,
        CharacterNamesPageRpc.Args(nameLanguage = languageSlug, wantedKind = kind.key, wantedLanguage = language),
        CharacterNamesPageRpc.Args.serializer(),
        NamesPage.serializer().nullable,
    )

    /** One part of a letter's list. @param letter empty for a language with one list. @return null when there is none. */
    suspend fun list(kind: NamesKind, languageSlug: String, letter: String, page: Int): DataResult<NamesList?> = calls.call(
        CharacterNamesListRpc.NAME,
        CharacterNamesListRpc.Args(
            nameLanguage = languageSlug,
            nameLetter = letter,
            pageNumber = page.toDouble(),
            wantedKind = kind.key,
            wantedLanguage = language,
        ),
        CharacterNamesListRpc.Args.serializer(),
        NamesList.serializer().nullable,
    )

    /** Names by chance. @param howMany 1 to 10. @return fewer when there are fewer. */
    suspend fun random(wish: NamesWish, howMany: Int): DataResult<List<CharacterName>> = calls.call(
        RandomCharacterNamesRpc.NAME,
        RandomCharacterNamesRpc.Args(
            howMany = howMany.toDouble(),
            nameLanguage = wish.languageSlug,
            nameLetter = wish.letter,
            wantedKind = wish.kind.key,
            wantedLanguage = language,
        ),
        RandomCharacterNamesRpc.Args.serializer(),
        ListSerializer(CharacterName.serializer()).nullable,
    ).map { it.orEmpty() }

    /** The names that mean [word], the best first, or else names spelled almost like it. Nobody keeps the word. */
    suspend fun withMeaning(kind: NamesKind, languageSlug: String?, word: String): DataResult<FoundNames> = calls.call(
        SearchCharacterNamesRpc.NAME,
        SearchCharacterNamesRpc.Args(
            nameLanguage = languageSlug,
            typedWords = word.take(LONGEST_NAME_SEARCH),
            wantedKind = kind.key,
            wantedLanguage = language,
        ),
        SearchCharacterNamesRpc.Args.serializer(),
        FoundNames.serializer(),
    )
}

/** The letters whose address is a name, because an address holds only a to z. */
private val namedLetters = mapOf(
    "a-circumflex" to "Â",
    "a-umlaut" to "Ä",
    "a-ring" to "Å",
    "a-breve" to "Ă",
    "ae" to "Æ",
    "i-circumflex" to "Î",
    "n-tilde" to "Ñ",
    "o-umlaut" to "Ö",
    "o-slash" to "Ø",
    "s-comma" to "Ș",
    "t-comma" to "Ț",
    // Names that start with none of the letters, such as names in another alphabet.
    "other" to "#",
)

/** The letters to choose from when any language will do. */
val plainNameLetters: List<String> = ('a'..'z').map { it.toString() }

/** A letter as people read it: "T" for "t", "Å" for "a-ring". */
fun letterOfSlug(slug: String): String = namedLetters[slug] ?: slug.uppercase()

/**
 * The languages that match what somebody types: the start of any word in the language's name, here or
 * in the language itself, so "sve" finds Swedish. Capitals and accents don't count.
 *
 * @param ownNameOf a language's own name by its code ("svenska"), or an empty text.
 * @return the matches in the same order; every language when nothing is typed. The names without a
 *   language have no name to match, so they show only then.
 */
fun languagesLike(languages: List<ListedLanguage>, typed: String, ownNameOf: (String) -> String): List<ListedLanguage> {
    val wanted = typed.trim().inPlainLetters()
    if (wanted.isEmpty()) return languages
    return languages.filter { language ->
        val label = language.label ?: return@filter false
        val names = "$label ${language.code?.let(ownNameOf).orEmpty()}".inPlainLetters()
        // A space in front of every word lets one search find the start of any of them.
        " $wanted" in " " + names.map { if (it.isLetterOrDigit()) it else ' ' }.joinToString("")
    }
}
