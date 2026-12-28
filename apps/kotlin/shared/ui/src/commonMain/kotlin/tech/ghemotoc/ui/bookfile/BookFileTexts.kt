/*
 * The words printed in a downloaded classic, in the reader's language (S1-E16-32; the website's
 * src/features/classic-download/lib/bookFileWords.ts).
 *
 * The publisher's page is Laura's text (LEGAL, 26 and 27 Dec 2026): change a line only with a new
 * yes from LEGAL, in every language.
 * Who calls it: rememberClassicBookMaker(), because only a screen knows the interface language.
 * What it calls next: the generated classicDownload texts and the brand settings.
 */
package tech.ghemotoc.ui.bookfile

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.classicDownload__file__byAuthor
import tech.ghemotoc.ui.resources.classicDownload__file__byUnknownAuthor
import tech.ghemotoc.ui.resources.classicDownload__file__characters
import tech.ghemotoc.ui.resources.classicDownload__file__contents
import tech.ghemotoc.ui.resources.classicDownload__file__coverDescription
import tech.ghemotoc.ui.resources.classicDownload__file__credit
import tech.ghemotoc.ui.resources.classicDownload__file__firstPublished
import tech.ghemotoc.ui.resources.classicDownload__file__holdsOneChapter
import tech.ghemotoc.ui.resources.classicDownload__file__holdsOneChapter_poem
import tech.ghemotoc.ui.resources.classicDownload__file__lastLine
import tech.ghemotoc.ui.resources.classicDownload__file__madeThisFile
import tech.ghemotoc.ui.resources.classicDownload__file__originalFirstPublished
import tech.ghemotoc.ui.resources.classicDownload__file__readItOn
import tech.ghemotoc.ui.resources.classicDownload__file__rights
import tech.ghemotoc.ui.resources.classicDownload__file__rightsOfOpenTranslation__by
import tech.ghemotoc.ui.resources.classicDownload__file__rightsOfOpenTranslation__by_sa
import tech.ghemotoc.ui.resources.classicDownload__file__rightsOfOpenTranslation__zero
import tech.ghemotoc.ui.resources.classicDownload__file__rightsOfTranslation
import tech.ghemotoc.ui.resources.classicDownload__file__shareAlikeCredit
import tech.ghemotoc.ui.resources.classicDownload__file__sourceEdition
import tech.ghemotoc.ui.resources.classicDownload__file__sourceOnBookPage
import tech.ghemotoc.ui.resources.classicDownload__file__translatedBy
import tech.ghemotoc.ui.resources.classicDownload__file__translatedFromBy
import tech.ghemotoc.ui.resources.common__chapterKinds__numbered
import tech.ghemotoc.ui.resources.common__chapterKinds__numbered_poem
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.chapterKindName
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.story.isPoetry
import tech.ghemotoc.ui.story.shownWriter

/** The database's words for a book whose author nobody knows. */
private val unknownAuthor = Regex("^(anonymous|unknown)\\b", RegexOption.IGNORE_CASE)

/**
 * The texts of one book's file, read on the screen and used after it.
 *
 * @property author the author as the book's page shows it.
 * @property words every sentence, but [BookFileWords.byAuthor] still with its blank.
 */
class BookFileTexts internal constructor(
    internal val author: String,
    private val words: BookFileWords,
    private val byUnknownAuthor: String,
    private val numberedChapter: String,
    private val kindNames: Map<String, String>,
) {
    internal val language: String get() = words.languageCode

    /** "Chapter 3", or a named part's name; a chapter without a number is only "Chapter". */
    internal fun placeName(kind: String, number: Int?): String =
        if (kind == NUMBERED_CHAPTER && number != null) {
            numberedChapter.filledWith(number.toString())
        } else {
            kindNames[kind] ?: kindNames.getValue(NUMBERED_CHAPTER)
        }

    /** The words with the line under the title: "by Victor Hugo", or the page's own "Traditional". */
    internal fun wordsFor(author: ClassicDownloadAnswer.Author): BookFileWords = words.copy(
        byAuthor = when {
            !author.isCollection -> words.byAuthor.filledWith(this.author)
            unknownAuthor.containsMatchIn(author.name) -> byUnknownAuthor
            else -> this.author
        },
    )
}

/** Reads the texts for [story] in the interface language. */
@Composable
internal fun bookFileTexts(story: StoryPageAnswer): BookFileTexts {
    val numbered = if (story.isPoetry) Res.string.common__chapterKinds__numbered_poem else Res.string.common__chapterKinds__numbered
    val kinds = story.chapters.mapNotNull { it.kind }.toSet() + NUMBERED_CHAPTER
    return BookFileTexts(
        author = story.shownWriter,
        words = sentences(story.isPoetry),
        byUnknownAuthor = stringResource(Res.string.classicDownload__file__byUnknownAuthor),
        numberedChapter = stringResource(numbered),
        kindNames = kinds.associateWith { stringResource(chapterKindName(it)) },
    )
}

/** The sentences as they are stored, with their blanks: stringResource() without values leaves them. */
@Composable
private fun sentences(isPoetry: Boolean): BookFileWords {
    val oneChapter =
        if (isPoetry) Res.string.classicDownload__file__holdsOneChapter_poem else Res.string.classicDownload__file__holdsOneChapter
    return BookFileWords(
        languageCode = interfaceLanguage(),
        productName = GhemotocBrand.productName,
        coverDescription = stringResource(Res.string.classicDownload__file__coverDescription),
        byAuthor = stringResource(Res.string.classicDownload__file__byAuthor),
        translatedBy = stringResource(Res.string.classicDownload__file__translatedBy),
        translatedFromBy = stringResource(Res.string.classicDownload__file__translatedFromBy),
        holdsOneChapter = stringResource(oneChapter),
        firstPublished = stringResource(Res.string.classicDownload__file__firstPublished),
        originalFirstPublished = stringResource(Res.string.classicDownload__file__originalFirstPublished),
        sourceEdition = stringResource(Res.string.classicDownload__file__sourceEdition),
        sourceOnBookPage = stringResource(Res.string.classicDownload__file__sourceOnBookPage),
        shareAlikeCredit = stringResource(Res.string.classicDownload__file__shareAlikeCredit),
        credit = stringResource(Res.string.classicDownload__file__credit),
        rights = stringResource(Res.string.classicDownload__file__rights),
        rightsOfTranslation = stringResource(Res.string.classicDownload__file__rightsOfTranslation),
        rightsOfOpenTranslation = mapOf(
            OpenLicenceKind.BY to stringResource(Res.string.classicDownload__file__rightsOfOpenTranslation__by),
            OpenLicenceKind.BY_SA to stringResource(Res.string.classicDownload__file__rightsOfOpenTranslation__by_sa),
            OpenLicenceKind.ZERO to stringResource(Res.string.classicDownload__file__rightsOfOpenTranslation__zero),
        ),
        madeThisFile = stringResource(Res.string.classicDownload__file__madeThisFile),
        readItOn = stringResource(Res.string.classicDownload__file__readItOn),
        contents = stringResource(Res.string.classicDownload__file__contents),
        characters = stringResource(Res.string.classicDownload__file__characters),
        lastLine = stringResource(Res.string.classicDownload__file__lastLine),
    )
}
