/*
 * What the database answers about a classic writer, and the small decisions about its words
 * (S1-E16-111; the website's src/features/authors/api/ and lib/authorWords.ts).
 * Who calls it: AuthorRepository, AuthorScreen and AuthorParts.
 * What it calls next: nothing. AuthorPageTest covers the decisions.
 */
package tech.ghemotoc.ui.authors

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** A portrait with the credit its licence asks for. @property licence public_domain, cc0, cc_by or cc_by_sa. */
@Serializable
data class AuthorPortrait(
    val path: String,
    val credit: String? = null,
    val licence: String,
    @SerialName("source_url") val sourceUrl: String,
)

/** One source of the writer's facts. */
@Serializable
data class AuthorSource(val label: String, val url: String)

/** The writer's texts in one language; a text nobody has written yet is missing. */
@Serializable
data class AuthorTexts(
    val lede: String? = null,
    val hook: String? = null,
    val bio: String? = null,
    @SerialName("fun_fact") val funFact: String? = null,
)

/** How many of the other works are of one kind. */
@Serializable
data class AuthorKind(val kind: String, val count: Int)

/** One language the works were written in. */
@Serializable
data class AuthorLanguage(val code: String)

/**
 * The page (classic_author_page()).
 *
 * @property id the key of the writer's list of works; a classic's writer is no member.
 * @property birthYear negative before Christ; null when nobody knows it.
 * @property kinds the kinds of the works besides [best].
 * @property best the work to start with.
 */
@Serializable
data class AuthorPageAnswer(
    val id: String,
    val slug: String,
    val name: String,
    @SerialName("birth_year") val birthYear: Int? = null,
    @SerialName("died_year") val diedYear: Int? = null,
    val pronoun: String? = null,
    val texts: Map<String, AuthorTexts> = emptyMap(),
    @SerialName("source_links") val sources: List<AuthorSource> = emptyList(),
    val portrait: AuthorPortrait? = null,
    @SerialName("works_count") val worksCount: Int = 0,
    val kinds: List<AuthorKind> = emptyList(),
    val languages: List<AuthorLanguage> = emptyList(),
    val best: StoryCardAnswer,
)

/** Which years are known, so which label stands before them. */
enum class YearsLabel { Lived, Born, Died }

/** The writer's years, ready to show. */
data class AuthorYears(val label: YearsLabel, val text: String)

/** "1839–1889", one year, or null when both are unknown. @param beforeChrist writes "700 BC". */
fun authorYears(birthYear: Int?, diedYear: Int?, beforeChrist: (Int) -> String): AuthorYears? {
    fun written(year: Int) = if (year < 0) beforeChrist(-year) else year.toString()
    return when {
        birthYear != null && diedYear != null -> AuthorYears(YearsLabel.Lived, "${written(birthYear)}–${written(diedYear)}")
        birthYear != null -> AuthorYears(YearsLabel.Born, written(birthYear))
        diedYear != null -> AuthorYears(YearsLabel.Died, written(diedYear))
        else -> null
    }
}

/** A text and the language it is in. */
data class TextInLanguage(val text: String, val language: String)

/** One text in the page's language, or in English when that has none; null when neither has it. */
fun authorText(texts: Map<String, AuthorTexts>, pageLanguage: String, text: (AuthorTexts) -> String?): TextInLanguage? =
    listOf(pageLanguage, "en").firstNotNullOfOrNull { language ->
        texts[language]?.let(text)?.let { TextInLanguage(it, language) }
    }

/** The languages the biography or the fun fact can be read in: the page's first, then English, then the others. */
fun biographyLanguages(texts: Map<String, AuthorTexts>, pageLanguage: String): List<String> {
    val written = texts.filterValues { it.bio != null || it.funFact != null }.keys.sorted()
    return (listOf(pageLanguage, "en").filter { it in written } + written).distinct()
}
