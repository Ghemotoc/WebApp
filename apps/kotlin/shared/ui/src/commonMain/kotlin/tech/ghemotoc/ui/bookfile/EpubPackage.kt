/*
 * Puts the pages of a book into an EPUB 3 file (S1-E16-32; Kotlin port of the website's
 * src/lib/epub/epubPackage.ts, for the classics' downloads only).
 *
 * It knows the EPUB rules and nothing about what stands on the pages:
 * - "mimetype" is the ZIP's first file and is stored uncompressed;
 * - META-INF/container.xml points to OEBPS/content.opf, which lists every file (the manifest) and
 *   the reading order (the spine), with the title, the author, the language and the date;
 * - nav.xhtml is the EPUB 3 table of contents, and toc.ncx the same list for older readers.
 * Who calls it: BookEpub.kt.
 * What it calls next: ZipWriter.kt.
 */
package tech.ghemotoc.ui.bookfile

import kotlin.time.Instant
import okio.BufferedSink
import okio.ByteString
import okio.ByteString.Companion.encodeUtf8
import tech.ghemotoc.core.rules.isRightToLeft

/**
 * One page: its file, its name in the contents and its XHTML body.
 *
 * @property languageCode the language of the page's words.
 * @property isChapter whether the contents list it.
 */
internal class EpubPage(
    val id: String,
    val name: String,
    val body: String,
    val languageCode: String,
    val isChapter: Boolean = false,
) {
    val fileName: String get() = "$id.xhtml"
}

/**
 * Everything the file holds.
 *
 * @property modifiedAt an ISO date and time. Every file inside the ZIP gets it too, so nothing says
 *   when the book was downloaded.
 * @property contentsHeading null in a file with one chapter: EPUB always needs its contents file,
 *   which then stays out of the reading order.
 * @property pages in the reading order; the contents stand before the first chapter.
 */
internal class EpubPackage(
    val title: String,
    val author: String,
    val languageCode: String,
    val identifier: String,
    val modifiedAt: String,
    val coverDescription: String,
    val contentsHeading: String?,
    val contentsLanguageCode: String,
    val pages: List<EpubPage>,
) {
    val chapters: List<EpubPage> get() = pages.filter { it.isChapter }
}

/** A text as XML allows it. */
internal fun escapeXml(text: String): String = buildString(text.length) {
    for (character in text) {
        when (character) {
            '&' -> append("&amp;")
            '<' -> append("&lt;")
            '>' -> append("&gt;")
            '"' -> append("&quot;")
            '\'' -> append("&apos;")
            else -> append(character)
        }
    }
}

/** container.xml: where the package file is. */
private const val CONTAINER_FILE = """<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles>
<rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
</rootfiles>
</container>
"""

/** A whole XHTML page around a body; the contents pass [runsRightToLeft], as they list the book's own names. */
private fun xhtmlPage(
    name: String,
    body: String,
    languageCode: String,
    runsRightToLeft: Boolean = isRightToLeft(languageCode),
): String {
    val language = escapeXml(languageCode)
    val direction = if (runsRightToLeft) " dir=\"rtl\"" else ""
    return """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="$language" lang="$language"$direction>
<head>
<meta charset="UTF-8"/>
<title>${escapeXml(name)}</title>
<link rel="stylesheet" type="text/css" href="style.css"/>
</head>
<body>
$body
</body>
</html>
"""
}

/** The table of contents (nav.xhtml), and where the text itself starts. */
private fun navPage(book: EpubPackage): String {
    val heading = book.contentsHeading ?: book.title
    val items = book.chapters.joinToString("\n") { """<li><a href="${it.fileName}">${escapeXml(it.name)}</a></li>""" }
    val first = book.chapters.first()
    val body = """<nav epub:type="toc" id="toc">
<h1>${escapeXml(heading)}</h1>
<ol>
$items
</ol>
</nav>
<nav epub:type="landmarks" hidden="">
<ol><li><a epub:type="bodymatter" href="${first.fileName}">${escapeXml(first.name)}</a></li></ol>
</nav>"""
    return xhtmlPage(heading, body, book.contentsLanguageCode, isRightToLeft(book.languageCode))
}

/** The older readers' table of contents (toc.ncx). */
private fun ncxFile(book: EpubPackage): String {
    val points = book.chapters.withIndex().joinToString("\n") { (index, page) ->
        """<navPoint id="point-${index + 1}" playOrder="${index + 1}">
<navLabel><text>${escapeXml(page.name)}</text></navLabel>
<content src="${page.fileName}"/>
</navPoint>"""
    }
    return """<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
<head><meta name="dtb:uid" content="${escapeXml(book.identifier)}"/></head>
<docTitle><text>${escapeXml(book.title)}</text></docTitle>
<navMap>
$points
</navMap>
</ncx>
"""
}

/** The reading order: the cover, the front pages, the contents, the chapters and the last page. */
private fun spineOf(book: EpubPackage): List<String> {
    val front = book.pages.takeWhile { !it.isChapter }.map { it.id }
    val rest = book.pages.drop(front.size).map { it.id }
    val contents = if (book.contentsHeading == null) emptyList() else listOf("nav")
    return listOf("cover") + front + contents + rest
}

/** The package file (content.opf): the details, every file and the reading order. */
private fun packageFile(book: EpubPackage, modified: String): String {
    // The empty line at the end is where the website lists pictures, which a classic's file never has.
    val pages = book.pages.joinToString("\n", postfix = "\n") {
        """<item id="${it.id}" href="${it.fileName}" media-type="application/xhtml+xml"/>"""
    }
    // Arabic and Hebrew books open from the right.
    val turning = if (isRightToLeft(book.languageCode)) " page-progression-direction=\"rtl\"" else ""
    val spine = spineOf(book).joinToString("\n") { """<itemref idref="$it"/>""" }
    return """<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="book-id" xml:lang="${escapeXml(book.languageCode)}">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
<dc:identifier id="book-id">${escapeXml(book.identifier)}</dc:identifier>
<dc:title>${escapeXml(book.title)}</dc:title>
<dc:creator>${escapeXml(book.author)}</dc:creator>
<dc:language>${escapeXml(book.languageCode)}</dc:language>
<meta property="dcterms:modified">$modified</meta>
<meta name="cover" content="cover-image"/>
</metadata>
<manifest>
<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
<item id="style" href="style.css" media-type="text/css"/>
<item id="cover-image" href="images/cover.jpg" media-type="image/jpeg" properties="cover-image"/>
<item id="cover" href="cover.xhtml" media-type="application/xhtml+xml"/>
$pages
</manifest>
<spine toc="ncx"$turning>
$spine
</spine>
</package>
"""
}

/** The cover page, with the cover picture filling it. */
private fun coverPage(book: EpubPackage): String = xhtmlPage(
    name = book.title,
    body = """<section class="cover" epub:type="cover">
<img src="images/cover.jpg" alt="${escapeXml(book.coverDescription)}"/>
</section>""",
    languageCode = book.languageCode,
)

/** The date format of files: UTC, without fractions of a second. */
internal fun wholeSeconds(isoDateTime: String): String =
    Instant.fromEpochSeconds(Instant.parse(isoDateTime).epochSeconds).toString()

/**
 * Writes the file, one page at a time.
 *
 * @param cover the cover as a JPEG.
 * @param sink where the file goes; the caller closes it.
 */
internal fun writeEpub(book: EpubPackage, cover: ByteString, sink: BufferedSink) {
    val modified = wholeSeconds(book.modifiedAt)
    val zip = ZipWriter(sink, ZipDate.from(modified))
    fun add(path: String, text: String) = zip.add(path, text.encodeUtf8())
    // Step 1: "mimetype" first and uncompressed, then the files that say what is where.
    zip.add("mimetype", "application/epub+zip".encodeUtf8(), isCompressed = false)
    add("META-INF/container.xml", CONTAINER_FILE)
    add("OEBPS/content.opf", packageFile(book, modified))
    add("OEBPS/toc.ncx", ncxFile(book))
    add("OEBPS/nav.xhtml", navPage(book))
    add("OEBPS/style.css", bookStylesheet)
    // Step 2: the cover and the pages.
    zip.add("OEBPS/images/cover.jpg", cover)
    add("OEBPS/cover.xhtml", coverPage(book))
    for (page in book.pages) add("OEBPS/${page.fileName}", xhtmlPage(page.name, page.body, page.languageCode))
    zip.finish()
}
