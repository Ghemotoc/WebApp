/*
 * What the plan of a book file is made from: the book's facts, its chapters and the words around
 * them (S1-E16-32; the first half of the website's src/lib/book-file/planBookFile.ts).
 * Who makes them: ClassicFacts.kt and BookFileTexts.kt.
 * Who reads them: PlanBookFile.kt.
 */
package tech.ghemotoc.ui.bookfile

import tech.ghemotoc.core.api.CastMember

/** How a chapter is laid out. */
enum class BookLayout { PROSE, PLAY, POEM, SCRIPT }

/**
 * One chapter as the reader received it.
 *
 * @property place "Chapter 3" or "Prologue", in the reader's language.
 * @property number the number for the contents; null for a prologue or another named part.
 * @property title the chapter's own title; empty when it has none.
 */
data class BookChapterSource(
    val place: String,
    val number: Int?,
    val title: String,
    val markdown: String,
    val layout: BookLayout,
    val isCentredPoem: Boolean = false,
)

/** The three open licenses a translation can have; each has its own words (LEGAL, 27 Dec 2026). */
enum class OpenLicenceKind { BY, BY_SA, ZERO }

/** A name in the file that opens an address. */
data class NamedLink(val name: String, val url: String)

/**
 * The book's facts, from the story page and classic_download().
 *
 * @property chapterUrl the address of the one chapter, when the file holds only one.
 * @property textChangedAt the newest date among the chapters, as an ISO date and time.
 * @property originalLanguageName "French", in the reader's language; null when it isn't known.
 * @property source null when only the book's page on the site may name it.
 * @property licence the license of a source that asks for credit.
 * @property translationLicence the translation's own open license (S1-E5-40).
 */
data class BookFacts(
    val title: String,
    val author: String,
    val languageCode: String,
    val bookUrl: String,
    val chapterUrl: String?,
    val textChangedAt: String,
    val isTranslation: Boolean,
    val translatorName: String?,
    val originalLanguageName: String?,
    val firstPublishedYear: Int?,
    val source: NamedLink?,
    val licence: NamedLink?,
    val mustShareAlike: Boolean,
    val translationLicence: NamedLink?,
    val translationLicenceKind: OpenLicenceKind,
    val playCast: List<CastMember>,
)

/**
 * The words around the book in the reader's language, with "%1$s" and "%2$s" where a name or a
 * year goes. The publisher's page is Laura's text (LEGAL, 26 and 27 Dec 2026): a line changes only
 * with a new yes from LEGAL, in every language.
 *
 * @property byAuthor "by Victor Hugo", or "by an unknown author": already filled in.
 */
data class BookFileWords(
    val languageCode: String,
    val productName: String,
    val coverDescription: String,
    val byAuthor: String,
    val translatedBy: String,
    val translatedFromBy: String,
    val holdsOneChapter: String,
    val firstPublished: String,
    val originalFirstPublished: String,
    val sourceEdition: String,
    val sourceOnBookPage: String,
    val shareAlikeCredit: String,
    val credit: String,
    val rights: String,
    val rightsOfTranslation: String,
    val rightsOfOpenTranslation: Map<OpenLicenceKind, String>,
    val madeThisFile: String,
    val readItOn: String,
    val contents: String,
    val characters: String,
    val lastLine: String,
)

private val blank = Regex("%(\\d)\\\$s")

/**
 * Fills in a sentence's blanks.
 *
 * @param values the words for "%1$s", "%2$s" and so on. They are never read as blanks themselves,
 *   whatever a book's title holds.
 */
internal fun String.filledWith(vararg values: String): String =
    blank.replace(this) { match -> values.getOrNull(match.groupValues[1].toInt() - 1) ?: match.value }
