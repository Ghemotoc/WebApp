/*
 * What the file of a classic says about its book, and which books can become one (S1-E16-32; the
 * website's src/features/classic-download/lib/classicBook.ts and downloadClassic.ts).
 * Who calls it: the story page asks mayHaveDownload before it asks the database; ClassicBookMaker
 * asks the rest.
 * What it calls next: SourceSite.kt, languageName() and the site's address from the brand settings.
 */
package tech.ghemotoc.ui.bookfile

import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.ClassicDownloadAnswer.PageText
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.reader.CENTRED
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.story.isClassic
import tech.ghemotoc.ui.story.publishedChapters

/** The layouts a file draws; a classic cookbook would lose its recipe tables. */
private val layoutsInFiles = setOf(null, "prose", "play", "poem")

/** The name that may stand nowhere in a file whose source only the site may name (LEGAL). */
private val unnamedSource = Regex("project\\s+gutenberg|gutenberg\\.org|gutenberg-tm", RegexOption.IGNORE_CASE)

/**
 * Whether the page should ask the database at all: a public classic whose every chapter can go in a
 * file. Members' stories never have a Download button (Robert, 26 Dec 2026: "the classics").
 */
val StoryPageAnswer.mayHaveDownload: Boolean
    get() {
        val isOpen = isClassic && isPublic && unavailableHere != true && matureGate == null
        val chapters = publishedChapters
        return isOpen && chapters.isNotEmpty() && chapters.all { it.isTranslated != false && it.layout in layoutsInFiles }
    }

/** Whether a file would name the source that it may not name (Laura, LEGAL, 26 Dec 2026). */
internal fun namesUnnamedSource(answer: ClassicDownloadAnswer, texts: List<String>): Boolean =
    answer.pageText == PageText.UNNAMED && texts.any(unnamedSource::containsMatchIn)

/**
 * The facts of the book for the plan.
 *
 * @param author the author as the book's page shows it.
 * @param chapterCode the one chapter's code, or null for the whole book.
 * @param language the interface language, for the name of the original's language.
 */
internal fun bookFacts(
    story: StoryPageAnswer,
    answer: ClassicDownloadAnswer,
    chapters: List<ChapterAnswer>,
    author: String,
    chapterCode: String?,
    language: String,
): BookFacts {
    val bookUrl = "${GhemotocBrand.siteUrl}/s/${story.slug}"
    val translationLicence = linkOf(answer.translationLicenceName, answer.translationLicenceUrl)
    val asksForCredit = answer.pageText == PageText.CC_BY || answer.pageText == PageText.CC_BY_SA
    return BookFacts(
        title = story.title,
        author = author,
        languageCode = story.languageCode,
        bookUrl = bookUrl,
        chapterUrl = chapterCode?.let { "$bookUrl/$it" },
        textChangedAt = newestChange(chapters),
        isTranslation = answer.isTranslation,
        translatorName = answer.translatorName,
        originalLanguageName = answer.originalLanguage?.takeIf { answer.isTranslation }?.let { languageName(it, language) },
        firstPublishedYear = answer.firstPublishedYear?.toInt(),
        source = sourceOf(answer),
        licence = if (asksForCredit) linkOf(answer.licenceName, answer.licenceUrl) else null,
        mustShareAlike = answer.pageText == PageText.CC_BY_SA,
        translationLicence = translationLicence,
        translationLicenceKind = licenceKindOf(translationLicence?.url.orEmpty()),
        playCast = chapters.firstOrNull { it.layout == "play" }?.playCast.orEmpty(),
    )
}

private fun linkOf(name: String?, url: String?): NamedLink? = if (name == null || url == null) null else NamedLink(name, url)

/** The source with its site's name. One the file may not name stays out whole. */
private fun sourceOf(answer: ClassicDownloadAnswer): NamedLink? {
    if (answer.pageText == PageText.UNNAMED) return null
    return linkOf(answer.sourceTitle, answer.sourceUrl)?.let { NamedLink(sourceTitleWithSite(it.name, it.url), it.url) }
}

/** Which of LEGAL's words an open license needs, by the address of its page at Creative Commons. */
private fun licenceKindOf(url: String): OpenLicenceKind = when {
    "/publicdomain/zero/" in url -> OpenLicenceKind.ZERO
    "/licenses/by-sa/" in url -> OpenLicenceKind.BY_SA
    else -> OpenLicenceKind.BY
}

/** The newest change among the chapters, for the file's own date. */
private fun newestChange(chapters: List<ChapterAnswer>): String =
    // The dates are all ISO texts in one time zone, so the last in the alphabet is the newest.
    chapters.maxOf { it.editedAt ?: it.publishedAt.orEmpty() }

/** The chapter as the plan takes it, named as the site names it ("Chapter 3", "Poem 3", "Prologue"). */
internal fun ChapterAnswer.asSource(texts: BookFileTexts): BookChapterSource {
    // Answers from before the chapters had kinds hold only the number.
    val kind = kind ?: NUMBERED_CHAPTER
    val number = if (this.kind == null) number else kindNumber
    return BookChapterSource(
        place = texts.placeName(kind, number),
        number = number,
        title = title,
        markdown = body.orEmpty(),
        layout = when (layout) {
            "play" -> BookLayout.PLAY
            "poem" -> BookLayout.POEM
            else -> BookLayout.PROSE
        },
        isCentredPoem = poemAlignment == CENTRED,
    )
}

