/*
 * Draws the plan of a downloaded classic as an EPUB (S1-E16-32; board B29c; Kotlin port of the
 * website's src/lib/book-file/bookFileToEpub.ts).
 *
 * The e-reader's own font and size stay in charge. Each page says its own language and direction,
 * because the publisher's page is in the reader's language and the chapters are in the book's.
 * Who calls it: ClassicBookMaker.
 * What it calls next: BlocksToXhtml.kt for the text and EpubPackage.kt for the file.
 */
package tech.ghemotoc.ui.bookfile

import okio.BufferedSink
import okio.ByteString

/**
 * Writes the book as an EPUB.
 *
 * @param cover the cover as a JPEG.
 * @param sink where the file goes; the caller closes it.
 */
fun writeBookEpub(plan: BookFilePlan, cover: ByteString, sink: BufferedSink) {
    val contents = plan.pages.filterIsInstance<BookPage.Contents>().firstOrNull()
    val book = EpubPackage(
        title = plan.title,
        author = plan.author,
        languageCode = plan.languageCode,
        identifier = plan.identifier,
        modifiedAt = plan.textChangedAt,
        coverDescription = plan.pages.filterIsInstance<BookPage.Cover>().first().description,
        contentsHeading = contents?.heading,
        contentsLanguageCode = if (contents == null) plan.languageCode else plan.wordsLanguageCode,
        pages = epubPages(plan, contents),
    )
    writeEpub(book, cover, sink)
}

/** The plan's pages as XHTML; the cover and the contents are the package's own work. */
private fun epubPages(plan: BookFilePlan, contents: BookPage.Contents?): List<EpubPage> {
    var chapterCount = 0
    return plan.pages.mapNotNull { page ->
        when (page) {
            is BookPage.Cover, is BookPage.Contents -> null
            is BookPage.Title -> EpubPage("title", plan.title, titleBody(page), plan.languageCode)
            // It has no heading (Laura, LEGAL), so the file names it by the title.
            is BookPage.Publisher -> EpubPage("publisher", plan.title, publisherBody(page), plan.wordsLanguageCode)
            is BookPage.Last -> EpubPage("last", plan.title, lastBody(page), plan.wordsLanguageCode)
            is BookPage.Chapter -> {
                val name = contents?.entries?.getOrNull(chapterCount)?.onOneLine ?: page.heading.onOneLine
                chapterCount++
                EpubPage("chapter-$chapterCount", name, chapterBody(page), plan.languageCode, isChapter = true)
            }
        }
    }
}

/** A heading's two parts, the place above the title. */
private fun headingToXhtml(heading: BookHeading): String =
    listOfNotNull(heading.place, heading.title).joinToString("<br/>", transform = ::escapeXml)

private fun titleBody(page: BookPage.Title): String {
    val lines = listOfNotNull(
        "<h1>${escapeXml(page.title)}</h1>",
        "<p>${escapeXml(page.author)}</p>",
        page.chapter?.let { """<p class="chapter">${headingToXhtml(it)}</p>""" },
        page.translatorLine?.let { """<p class="translator">${escapeXml(it)}</p>""" },
        """<p class="made-by">${escapeXml(page.madeBy)}</p>""",
    )
    return section("""class="title-page plain" epub:type="titlepage"""", lines)
}

private fun publisherBody(page: BookPage.Publisher): String =
    section("""class="publisher plain" epub:type="copyright-page"""", page.paragraphs.map { "<p>${runsToXhtml(it)}</p>" })

/** One chapter; a play's characters come first. */
private fun chapterBody(page: BookPage.Chapter): String {
    val lines = listOfNotNull(
        "<h1>${headingToXhtml(page.heading)}</h1>",
        page.cast?.let(::castSection),
        blocksToXhtml(page.blocks),
    )
    return section("""epub:type="chapter"""", lines)
}

private fun castSection(cast: BookCast): String {
    val members = cast.members.map { member ->
        val note = if (member.note.isEmpty()) "" else " ${escapeXml(member.note)}"
        "<p><strong>${escapeXml(member.name)}</strong>$note</p>"
    }
    return section("""class="cast"""", listOf("<h2>${escapeXml(cast.heading)}</h2>") + members)
}

private fun lastBody(page: BookPage.Last): String {
    val link = """<a href="${escapeXml(page.linkUrl)}">${escapeXml(page.linkText)}</a>"""
    return section("""class="last plain" epub:type="backmatter"""", listOf("<p>${escapeXml(page.line)}</p>", "<p>$link</p>"))
}

/** Lines inside one section. */
private fun section(attributes: String, lines: List<String>): String =
    lines.joinToString("\n", prefix = "<section $attributes>\n", postfix = "\n</section>")
