/*
 * The parts of a Word file around its text: what is where, the look of each style, the lists, the
 * footnotes and a picture's drawing (S1-E16-41; ECMA-376, Office Open XML).
 * Who calls it: WordFile.kt and WordParagraphs.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.ownfiles

import kotlin.math.roundToInt
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.escapeXml

private const val XML = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"""
private const val WORDS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
private const val LINKS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
private const val PACKAGE_LINKS = "http://schemas.openxmlformats.org/package/2006/relationships"
private const val PROPERTIES = "http://schemas.openxmlformats.org/package/2006/metadata/core-properties"
private const val DRAWING = "http://schemas.openxmlformats.org/drawingml/2006"
private const val WORD_TYPE = "application/vnd.openxmlformats-officedocument.wordprocessingml"

/** A picture is at most six inches wide, the room between the margins; Word counts 9525 parts to a pixel. */
private const val WIDEST_PICTURE = 576
private const val PARTS_PER_PIXEL = 9525

/** Word cuts a picture's name after this many letters; the description stays whole. */
private const val MOST_LETTERS_IN_NAME = 100

/** What kind each part is. */
internal const val WORD_CONTENT_TYPES = XML +
    """<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">""" +
    """<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>""" +
    """<Default Extension="xml" ContentType="application/xml"/><Default Extension="jpg" ContentType="image/jpeg"/>""" +
    """<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>""" +
    """<Override PartName="/word/document.xml" ContentType="$WORD_TYPE.document.main+xml"/>""" +
    """<Override PartName="/word/styles.xml" ContentType="$WORD_TYPE.styles+xml"/>""" +
    """<Override PartName="/word/numbering.xml" ContentType="$WORD_TYPE.numbering+xml"/>""" +
    """<Override PartName="/word/footnotes.xml" ContentType="$WORD_TYPE.footnotes+xml"/></Types>"""

/** Where the document and the words about it are. */
internal const val WORD_PACKAGE_LINKS = XML + """<Relationships xmlns="$PACKAGE_LINKS">""" +
    """<Relationship Id="document" Type="$LINKS/officeDocument" Target="word/document.xml"/>""" +
    """<Relationship Id="properties" Type="$PACKAGE_LINKS/metadata/core-properties" Target="docProps/core.xml"/>""" +
    "</Relationships>"

/** The title, the writer and when the work last changed; never when the file was made. */
internal fun wordProperties(title: String, writer: String, changedAt: String): String = XML +
    """<cp:coreProperties xmlns:cp="$PROPERTIES" """ +
    """xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" """ +
    """xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">""" +
    "<dc:title>${escapeXml(title)}</dc:title><dc:creator>${escapeXml(writer)}</dc:creator>" +
    """<dcterms:modified xsi:type="dcterms:W3CDTF">$changedAt</dcterms:modified></cp:coreProperties>"""

/** The document around its paragraphs, with an inch of margin on every side. */
internal fun wordDocument(paragraphs: String): String = XML +
    """<w:document xmlns:w="$WORDS" xmlns:r="$LINKS" xmlns:wp="$DRAWING/wordprocessingDrawing" """ +
    """xmlns:a="$DRAWING/main" xmlns:pic="$DRAWING/picture"><w:body>$paragraphs""" +
    """<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>""" +
    """<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="708" w:footer="708" w:gutter="0"/>""" +
    "</w:sectPr></w:body></w:document>"

/** Everything the document points to. */
internal fun wordDocumentLinks(addresses: List<String>, pictureCount: Int): String = buildString {
    append(XML).append("""<Relationships xmlns="$PACKAGE_LINKS">""")
    for (part in listOf("styles", "numbering", "footnotes")) {
        append("""<Relationship Id="$part" Type="$LINKS/$part" Target="$part.xml"/>""")
    }
    for (number in 1..pictureCount) {
        append("""<Relationship Id="picture$number" Type="$LINKS/image" Target="media/image$number.jpg"/>""")
    }
    addresses.forEachIndexed { index, address ->
        val target = escapeXml(address)
        append("""<Relationship Id="link${index + 1}" Type="$LINKS/hyperlink" Target="$target" TargetMode="External"/>""")
    }
    append("</Relationships>")
}

/** The language tag Word's spelling check knows ("ro" is Romanian from Romania). */
private fun wordLanguage(code: String): String = when (code) {
    "ro" -> "ro-RO"
    "en" -> "en-GB"
    else -> code
}

/** The look of every style: 12-point text, and headings that Word lists in its contents. */
internal fun wordStyles(languageCode: String): String {
    val language = escapeXml(wordLanguage(languageCode))
    return XML + """<w:styles xmlns:w="$WORDS"><w:docDefaults><w:rPrDefault><w:rPr>""" +
        """<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/>""" +
        """<w:sz w:val="24"/><w:szCs w:val="24"/><w:lang w:val="$language" w:eastAsia="$language" w:bidi="$language"/>""" +
        """</w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="160" w:line="276" w:lineRule="auto"/></w:pPr>""" +
        "</w:pPrDefault></w:docDefaults>" +
        """<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>""" +
        """<w:style w:type="character" w:default="1" w:styleId="DefaultParagraphFont">""" +
        """<w:name w:val="Default Paragraph Font"/></w:style>""" +
        heading("Title", "Title", size = 56, level = null) +
        heading("Heading1", "heading 1", size = 32, level = 0) +
        heading("Heading2", "heading 2", size = 28, level = 1) +
        heading("Heading3", "heading 3", size = 24, level = 2) +
        paragraphStyle("Quote", "Quote", """<w:pPr><w:ind w:left="720"/></w:pPr><w:rPr><w:i/><w:iCs/></w:rPr>""") +
        paragraphStyle(
            "FootnoteText",
            "footnote text",
            """<w:pPr><w:spacing w:after="0" w:line="240" w:lineRule="auto"/></w:pPr><w:rPr><w:sz w:val="20"/><w:szCs w:val="20"/></w:rPr>""",
        ) +
        characterStyle("Hyperlink", "Hyperlink", """<w:color w:val="0563C1"/><w:u w:val="single"/>""") +
        characterStyle("FootnoteReference", "footnote reference", """<w:vertAlign w:val="superscript"/>""") +
        "</w:styles>"
}

/** @param level the heading's place in the contents, from 0; null for the title. */
private fun heading(id: String, name: String, size: Int, level: Int?): String {
    val place = level?.let { """<w:outlineLvl w:val="$it"/>""" }.orEmpty()
    val space = """<w:keepNext/><w:keepLines/><w:spacing w:before="240" w:after="120"/>"""
    return paragraphStyle(
        id,
        name,
        """<w:next w:val="Normal"/><w:qFormat/><w:pPr>$space$place</w:pPr>""" +
            """<w:rPr><w:b/><w:bCs/><w:sz w:val="$size"/><w:szCs w:val="$size"/></w:rPr>""",
    )
}

private fun paragraphStyle(id: String, name: String, look: String): String =
    """<w:style w:type="paragraph" w:styleId="$id"><w:name w:val="$name"/><w:basedOn w:val="Normal"/>$look</w:style>"""

private fun characterStyle(id: String, name: String, look: String): String =
    """<w:style w:type="character" w:styleId="$id"><w:name w:val="$name"/><w:rPr>$look</w:rPr></w:style>"""

/**
 * The lists: number 1 is every list of dots, and each numbered list has one of its own, so it starts
 * where the writer started it.
 */
internal fun wordNumbering(firstNumbers: List<Int>): String = buildString {
    append(XML).append("""<w:numbering xmlns:w="$WORDS">""")
    append(listLook(0, "bullet" to "•", "bullet" to "◦"))
    append(listLook(1, "decimal" to "%1.", "lowerLetter" to "%2."))
    append("""<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>""")
    firstNumbers.forEachIndexed { index, first ->
        append("""<w:num w:numId="${index + 2}"><w:abstractNumId w:val="1"/>""")
        for (level in 0..1) {
            append("""<w:lvlOverride w:ilvl="$level"><w:startOverride w:val="$first"/></w:lvlOverride>""")
        }
        append("</w:num>")
    }
    append("</w:numbering>")
}

/** A list's look: the kind and the mark of each of its levels. */
private fun listLook(id: Int, vararg levels: Pair<String, String>): String =
    levels.withIndex().joinToString("", """<w:abstractNum w:abstractNumId="$id">""", "</w:abstractNum>") { (level, look) ->
        val (kind, mark) = look
        val indent = """<w:pPr><w:ind w:left="${720 * (level + 1)}" w:hanging="360"/></w:pPr>"""
        """<w:lvl w:ilvl="$level"><w:start w:val="1"/><w:numFmt w:val="$kind"/>""" +
            """<w:lvlText w:val="$mark"/><w:lvlJc w:val="left"/>$indent</w:lvl>"""
    }

/** The footnotes; the first two are the lines Word draws above them. */
internal fun wordFootnotes(notes: List<String>): String = buildString {
    append(XML).append("""<w:footnotes xmlns:w="$WORDS">""")
    append("""<w:footnote w:type="separator" w:id="-1"><w:p><w:r><w:separator/></w:r></w:p></w:footnote>""")
    append("""<w:footnote w:type="continuationSeparator" w:id="0"><w:p><w:r><w:continuationSeparator/></w:r></w:p></w:footnote>""")
    notes.forEachIndexed { index, note ->
        append("""<w:footnote w:id="${index + 1}"><w:p><w:pPr><w:pStyle w:val="FootnoteText"/></w:pPr>""")
        append("""<w:r><w:rPr><w:rStyle w:val="FootnoteReference"/></w:rPr><w:footnoteRef/></w:r>""")
        append("<w:r>${wordText(" $note")}</w:r></w:p></w:footnote>")
    }
    append("</w:footnotes>")
}

/** A picture between the lines, never wider than the page's room. */
internal fun wordPicture(picture: BookPicture, number: Int, description: String): String {
    val scale = minOf(1.0, WIDEST_PICTURE.toDouble() / picture.width)
    val size = """cx="${(picture.width * scale * PARTS_PER_PIXEL).roundToInt()}" cy="${(picture.height * scale * PARTS_PER_PIXEL).roundToInt()}""""
    val name = escapeXml(description.take(MOST_LETTERS_IN_NAME))
    val about = """id="$number" name="$name" descr="${escapeXml(description)}""""
    return """<w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent $size/><wp:docPr $about/>""" +
        """<a:graphic><a:graphicData uri="$DRAWING/picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="$number" name="$name"/>""" +
        """<pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="picture$number"/><a:stretch><a:fillRect/></a:stretch>""" +
        """</pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext $size/></a:xfrm>""" +
        """<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing>"""
}
