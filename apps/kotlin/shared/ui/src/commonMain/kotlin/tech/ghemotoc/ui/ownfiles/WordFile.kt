/*
 * Writes an OwnFile as a Word document (S1-E16-41; the website's src/lib/word/storyToWord.ts, which
 * uses a library the apps don't have).
 *
 * A Word file is a ZIP of XML parts (ECMA-376, Office Open XML). Headings, lists, footnotes and the
 * language are Word's own, so its contents list and screen readers work.
 * Who calls it: OwnFileWriter.kt.
 * What it calls next: WordParagraphs.kt for the text, WordParts.kt for the parts that never change.
 */
package tech.ghemotoc.ui.ownfiles

import okio.BufferedSink
import okio.ByteString.Companion.encodeUtf8
import tech.ghemotoc.core.rules.isRightToLeft
import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.ZipDate
import tech.ghemotoc.ui.bookfile.ZipWriter
import tech.ghemotoc.ui.bookfile.wholeSeconds

/**
 * Writes the document.
 *
 * @param pictures the pictures that arrived, by their ID.
 * @param sink where the file goes; the caller closes it.
 */
internal fun writeWord(file: OwnFile, pictures: Map<String, BookPicture>, sink: BufferedSink) {
    // Step 1: the text, which finds the footnotes, links, lists and pictures on its way.
    val paragraphs = WordParagraphs(pictures, isRightToLeft(file.languageCode))
    val body = buildString {
        append(openingOf(file, paragraphs))
        file.parts.forEach { append(partOf(it, paragraphs)) }
        if (file.parts.isEmpty() && file.note != null) append(paragraphs.paragraph(listOf(BookRun(file.note))))
    }
    // Step 2: every part of the ZIP, in the order Word itself writes them.
    val changedAt = wholeSeconds(file.changedAt)
    val zip = ZipWriter(sink, ZipDate.from(changedAt))
    fun add(path: String, text: String) = zip.add(path, text.encodeUtf8())
    add("[Content_Types].xml", WORD_CONTENT_TYPES)
    add("_rels/.rels", WORD_PACKAGE_LINKS)
    add("docProps/core.xml", wordProperties(file.title, file.writerName, changedAt))
    add("word/document.xml", wordDocument(body))
    add("word/_rels/document.xml.rels", wordDocumentLinks(paragraphs.links, paragraphs.usedPictures.size))
    add("word/styles.xml", wordStyles(file.languageCode))
    add("word/numbering.xml", wordNumbering(paragraphs.numberedLists))
    add("word/footnotes.xml", wordFootnotes(paragraphs.footnotes))
    paragraphs.usedPictures.forEachIndexed { index, picture ->
        // A JPEG is already small, so it is only stored.
        zip.add("word/media/image${index + 1}.jpg", picture.jpeg, isCompressed = false)
    }
    zip.finish()
}

/** The title, the writer and the lines about the work. */
private fun openingOf(file: OwnFile, paragraphs: WordParagraphs): String = buildString {
    append(paragraphs.paragraph(listOf(BookRun(file.title)), WordLook(style = "Title")))
    append(paragraphs.paragraph(listOf(BookRun(file.byLine, isItalic = true))))
    append(paragraphs.of(file.details.map { it.asLine }))
}

/** One part, on a new page. */
private fun partOf(part: OwnPart, paragraphs: WordParagraphs): String = buildString {
    append(paragraphs.paragraph(listOf(BookRun(part.heading)), WordLook(style = "Heading1", startsPage = true)))
    if (part.facts != null) append(paragraphs.of(listOf(BookBlock.Line(listOf(BookRun(part.facts, isItalic = true))))))
    append(paragraphs.of(part.blocks))
}
