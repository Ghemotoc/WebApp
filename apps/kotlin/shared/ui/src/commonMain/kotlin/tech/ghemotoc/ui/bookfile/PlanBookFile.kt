/*
 * Works out the pages of a downloaded classic: cover, title page, publisher's page, contents,
 * chapters, last page (S1-E16-32; board B29c; Kotlin port of the website's
 * src/lib/book-file/planBookFile.ts).
 *
 * The publisher's page follows Laura's words (LEGAL, 26 and 27 Dec 2026): a line whose fact is
 * missing is left out, a source that asks for credit carries it with its license, and there is no
 * ISBN, no copyright sign and no day of the download. The plan only knows the book, never the reader.
 * contracts/rule-cases/book-file.json holds the cases that the website and the apps both pass.
 * Who calls it: ClassicBookMaker.
 * What it calls next: chapterBlocks().
 */
package tech.ghemotoc.ui.bookfile

/**
 * The plan of the file.
 *
 * @param chapters every chapter of the book, or the one the reader picked.
 * @param words the words around the book.
 */
fun planBookFile(facts: BookFacts, chapters: List<BookChapterSource>, words: BookFileWords): BookFilePlan {
    // Step 1: a file with one chapter names it on the first pages and needs no contents.
    val onlyChapter = if (facts.chapterUrl == null) null else chapters.firstOrNull()?.heading
    val address = shownAddress(facts.bookUrl)
    // Step 2: the pages in the order of board B29c.
    val pages = buildList {
        add(BookPage.Cover(words.coverDescription.filledWith(facts.title, facts.author)))
        add(titlePage(facts, words, onlyChapter))
        add(publisherPage(facts, words, onlyChapter))
        if (onlyChapter == null) add(BookPage.Contents(words.contents, chapters.map { it.contentsEntry }))
        addAll(chapterPages(facts, chapters, words))
        add(BookPage.Last(words.lastLine.filledWith(facts.title, words.productName), address, facts.bookUrl))
    }
    // Step 3: the file's own details.
    return BookFilePlan(
        title = facts.title,
        author = facts.author,
        languageCode = facts.languageCode,
        wordsLanguageCode = words.languageCode,
        identifier = facts.chapterUrl ?: facts.bookUrl,
        textChangedAt = facts.textChangedAt,
        pages = pages,
    )
}

/** An address as people read it: without "https://". */
private fun shownAddress(url: String): String = url.removePrefix("https://").removePrefix("http://")

/** The heading of a chapter: a title that only repeats the place isn't printed twice. */
private val BookChapterSource.heading: BookHeading
    get() {
        val ownTitle = title.trim()
        return BookHeading(place, ownTitle.takeUnless { it.isEmpty() || it.lowercase() == place.lowercase() })
    }

/** The contents' line: the number and the title, or the place when it says it all. */
private val BookChapterSource.contentsEntry: BookContentsEntry
    get() {
        val ownTitle = heading.title
        val isNumbered = number != null && ownTitle != null
        return if (isNumbered) BookContentsEntry(number, ownTitle) else BookContentsEntry(null, heading.onOneLine)
    }

/** The first page inside. */
private fun titlePage(facts: BookFacts, words: BookFileWords, onlyChapter: BookHeading?) = BookPage.Title(
    title = facts.title,
    author = facts.author,
    chapter = onlyChapter,
    translatorLine = facts.translatorName?.let { words.translatedBy.filledWith(it) },
    madeBy = words.productName,
)

/** The publisher's page, in Laura's order. */
private fun publisherPage(facts: BookFacts, words: BookFileWords, onlyChapter: BookHeading?): BookPage {
    val address = shownAddress(facts.bookUrl)
    return BookPage.Publisher(
        buildList {
            add(listOf(BookRun(facts.title, isBold = true), BookRun("\n${words.byAuthor}")))
            if (onlyChapter != null) add(listOf(BookRun(words.holdsOneChapter.filledWith(onlyChapter.onOneLine))))
            addAll(editionLines(facts, words).map { listOf(BookRun(it)) })
            add(sourceParagraph(facts, words))
            add(rightsParagraph(facts, words))
            add(listOf(BookRun(words.madeThisFile.filledWith(words.productName))))
            add(withLink(words.readItOn.filledWith(words.productName, address), NamedLink(address, facts.bookUrl)))
        },
    )
}

/** Who translated it and when it was first published. */
private fun editionLines(facts: BookFacts, words: BookFileWords): List<String> {
    val language = facts.originalLanguageName
    val translator = facts.translatorName?.let {
        if (language == null) words.translatedBy.filledWith(it) else words.translatedFromBy.filledWith(language, it)
    }
    // The site knows only the original's year, so a translation says whose year it is.
    val yearWords = if (facts.isTranslation) words.originalFirstPublished else words.firstPublished
    val year = facts.firstPublishedYear?.let { yearWords.filledWith(it.toString()) }
    return listOfNotNull(translator, year)
}

/** The source with its credit, or the line that sends the reader to the book's page. */
private fun sourceParagraph(facts: BookFacts, words: BookFileWords): List<BookRun> {
    val source = facts.source ?: return listOf(BookRun(words.sourceOnBookPage.filledWith(words.productName)))
    val sourceLine = withLink(words.sourceEdition.filledWith(source.name), source)
    val licence = facts.licence ?: return sourceLine
    val credit = if (facts.mustShareAlike) words.shareAlikeCredit else words.credit
    return sourceLine + BookRun("\n") + withLink(credit.filledWith(licence.name), licence)
}

/** Whether the work is free, and under which license an open-license translation is shared. */
private fun rightsParagraph(facts: BookFacts, words: BookFileWords): List<BookRun> {
    val licence = facts.translationLicence
    if (licence != null) {
        val line = words.rightsOfOpenTranslation.getValue(facts.translationLicenceKind)
        return withLink(line.filledWith(licence.name, words.productName), licence)
    }
    val line = if (facts.isTranslation) words.rightsOfTranslation else words.rights
    return listOf(BookRun(line.filledWith(words.productName)))
}

/** A finished sentence with one part of it as a link; one plain piece when that part isn't in it. */
private fun withLink(sentence: String, link: NamedLink): List<BookRun> {
    // The last place, because the sentence puts the name after its own words ("Source edition: …").
    val start = sentence.lastIndexOf(link.name)
    if (link.name.isEmpty() || start < 0) return listOf(BookRun(sentence))
    return listOf(
        BookRun(sentence.take(start)),
        BookRun(link.name, link = link.url),
        BookRun(sentence.drop(start + link.name.length)),
    ).filter { it.text.isNotEmpty() }
}

/** The chapters' pages; a play's characters stand before its first play chapter. */
private fun chapterPages(facts: BookFacts, chapters: List<BookChapterSource>, words: BookFileWords): List<BookPage> {
    val firstPlay = chapters.indexOfFirst { it.layout == BookLayout.PLAY }
    val cast = BookCast(words.characters, facts.playCast).takeIf { facts.playCast.isNotEmpty() }
    return chapters.mapIndexed { index, chapter ->
        BookPage.Chapter(chapter.heading, cast.takeIf { index == firstPlay }, chapterBlocks(chapter))
    }
}
