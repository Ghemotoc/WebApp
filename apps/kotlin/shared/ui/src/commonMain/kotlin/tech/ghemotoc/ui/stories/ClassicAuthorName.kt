/*
 * The author of a classic, in the app's language (S1-E18-29), as src/lib/classicAuthorName.ts does.
 * About 1,600 classics have no known author, so the database holds a description in English in the
 * author's place: "Hindu scripture", "Traditional (Swedish)". A description is translated; a real
 * name never is (Robert, 24 Dec 2026).
 * Who calls it: every place that shows a story's writer, and only for classics, so a member who
 * picks "Anonymous" as a pen name keeps it.
 * What it calls next: the app texts from authorNames.json and the phone's own list of languages.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.authorNames__ancientEgyptian
import tech.ghemotoc.ui.resources.authorNames__anonymous
import tech.ghemotoc.ui.resources.authorNames__bahai
import tech.ghemotoc.ui.resources.authorNames__buddhist
import tech.ghemotoc.ui.resources.authorNames__christian
import tech.ghemotoc.ui.resources.authorNames__confucian
import tech.ghemotoc.ui.resources.authorNames__gnostic
import tech.ghemotoc.ui.resources.authorNames__hindu
import tech.ghemotoc.ui.resources.authorNames__islamic
import tech.ghemotoc.ui.resources.authorNames__jewish
import tech.ghemotoc.ui.resources.authorNames__latterDaySaint
import tech.ghemotoc.ui.resources.authorNames__norse
import tech.ghemotoc.ui.resources.authorNames__orphic
import tech.ghemotoc.ui.resources.authorNames__shinto
import tech.ghemotoc.ui.resources.authorNames__sikh
import tech.ghemotoc.ui.resources.authorNames__taoist
import tech.ghemotoc.ui.resources.authorNames__traditional
import tech.ghemotoc.ui.resources.authorNames__unknownLyricist
import tech.ghemotoc.ui.story.interfaceLanguage

/** The descriptions the database holds, in lower case, and their words. */
private val DESCRIPTIONS: Map<String, StringResource> = mapOf(
    "traditional" to Res.string.authorNames__traditional,
    "anonymous" to Res.string.authorNames__anonymous,
    "unknown lyricist" to Res.string.authorNames__unknownLyricist,
    "christian scripture" to Res.string.authorNames__christian,
    "jewish scripture" to Res.string.authorNames__jewish,
    "islamic scripture" to Res.string.authorNames__islamic,
    "hindu scripture" to Res.string.authorNames__hindu,
    "buddhist scripture" to Res.string.authorNames__buddhist,
    "confucian scripture" to Res.string.authorNames__confucian,
    "taoist scripture" to Res.string.authorNames__taoist,
    "shinto scripture" to Res.string.authorNames__shinto,
    "sikh scripture" to Res.string.authorNames__sikh,
    "gnostic scripture" to Res.string.authorNames__gnostic,
    "latter day saint scripture" to Res.string.authorNames__latterDaySaint,
    "bahá'í scripture" to Res.string.authorNames__bahai,
    "norse tradition" to Res.string.authorNames__norse,
    "orphic tradition" to Res.string.authorNames__orphic,
    "ancient egyptian religion" to Res.string.authorNames__ancientEgyptian,
)

/** The languages that stand in brackets after a description, as in "Traditional (Polish)". */
private val LANGUAGES_IN_BRACKETS =
    "ang ar be ca ch cs cy da de en es fa fr ga gmh hr it ja kk ky la mh mi ms niu nl no non pap pl pt qu ro ru sm sv to uk zh"
        .split(" ")

/** A description, then perhaps something in brackets at the end. */
private val DESCRIPTION_AND_BRACKETS = Regex("""([^()]+?)(?: \((.+)\))?""")

/** The language the database writes its descriptions in. */
private const val DATABASE_LANGUAGE = "en"

/**
 * A description that stands for an author.
 *
 * @property words the description in the app's language.
 * @property languageCode the language in brackets, or null when the brackets hold an English note
 *   ("Pali Canon"), which a translated description leaves out.
 */
data class AuthorDescription(val words: StringResource, val languageCode: String?)

/** What [name] describes, or null for a real author's name. */
fun authorDescription(name: String): AuthorDescription? {
    val parts = DESCRIPTION_AND_BRACKETS.matchEntire(name)?.groupValues ?: return null
    // Both apostrophes of "Bahá'í" count, the typed one and the printed one.
    val words = DESCRIPTIONS[parts[1].lowercase().replace('’', '\'')] ?: return null
    val inBrackets = parts[2]
    val code = LANGUAGES_IN_BRACKETS.takeIf { inBrackets.isNotEmpty() }
        ?.find { languageName(it, DATABASE_LANGUAGE) == inBrackets }
    return AuthorDescription(words, code)
}

/**
 * A classic's author as a page shows it.
 *
 * @param name the author as the database gives it.
 * @return "Traditionell (svenska)" for "Traditional (Swedish)" in Swedish; the name as it is for a
 *   real author and in English, which is the database's own language.
 */
@Composable
internal fun classicAuthorName(name: String): String {
    val language = interfaceLanguage()
    if (language == DATABASE_LANGUAGE) return name
    val description = authorDescription(name) ?: return name
    val words = stringResource(description.words)
    val code = description.languageCode ?: return words
    val inBrackets = languageName(code, language)
    // A phone that doesn't know the language answers with its code, which says nothing to a reader.
    return if (inBrackets == code) words else "$words ($inBrackets)"
}
