/*
 * Puts into a phone's finished PDF what the phone can't write itself (S1-E16-32): the cover, links
 * that open on a press, the list of chapters, the title, the author and the language.
 *
 * Android's PDF maker writes only pages. Apple's also writes the day the file was made, which must
 * not be in it (Vera, PRIVACY, 27 Dec 2026), so that object is emptied. The changes are added at
 * the end of the file, as the PDF standard provides (ISO 32000-1, 7.5.6, incremental updates).
 * Who calls it: BookPdf.kt.
 * What it calls next: PdfObjects.kt.
 */
package tech.ghemotoc.ui.bookfile.pdf

import okio.Buffer
import okio.ByteString
import tech.ghemotoc.ui.bookfile.BookPicture

/** What the file says about itself; [changedAt] is when the text last changed on the site. */
data class PdfAbout(
    val title: String,
    val author: String,
    val maker: String,
    val languageCode: String,
    val changedAt: String,
)

/** A place on a page, in points from the top left. [page] counts from 0. */
data class PdfPlace(val page: Int, val left: Float, val top: Float, val right: Float, val bottom: Float)

/** Words that open something: an [address], or the chapter whose place in the list is [chapter]. */
data class PdfLink(val place: PdfPlace, val address: String? = null, val chapter: Int? = null)

/** Where a chapter starts, and its line in the PDF reader's list. */
data class PdfChapterStart(val name: String, val page: Int, val top: Float)

/** Everything that is added to the pages. The cover fills the height of the first one; without a cover the first page stays. */
data class PdfMarks(
    val about: PdfAbout,
    val cover: BookPicture?,
    val links: List<PdfLink>,
    val chapters: List<PdfChapterStart>,
    val pageWidth: Float,
    val pageHeight: Float,
)

/** How many digits an address in a PDF's table has. */
private const val ADDRESS_DIGITS = 10

/** How many letters of a date say the day: "2026-12-27". */
private const val DAY_LENGTH = 10

/**
 * Adds [marks] to a PDF.
 *
 * @param pdf the phone's file; its first page is empty when there is a cover to put on it.
 * @throws okio.IOException when the file has a form this code doesn't know.
 */
fun finishPdf(pdf: ByteArray, marks: PdfMarks): ByteArray = PdfFinish(pdf, marks).write()

/** One file on its way to its last form. */
private class PdfFinish(private val pdf: ByteArray, private val marks: PdfMarks) {
    private val objects = PdfObjects(pdf)
    private val pages = objects.pageNumbers()
    private val output = Buffer()
    private val addresses = mutableMapOf<Int, Long>()
    private var nextNumber = objects.nextNumber

    fun write(): ByteArray {
        // Step 1: the phone's own words about the file go, together with today's date.
        val oldInfo = objects.infoNumber?.let(objects::rangeOf)
        val pdfWithoutInfo = pdf.copyOf()
        if (oldInfo != null) {
            // The "<<" and ">>" stay, so the object is still a dictionary, only an empty one.
            for (index in oldInfo.first + 2..oldInfo.last - 2) pdfWithoutInfo[index] = ' '.code.toByte()
        }
        output.write(pdfWithoutInfo).writeUtf8("\n")
        // Step 2: the new parts.
        marks.cover?.let(::writeCover)
        writeLinks()
        val outline = writeChapterList()
        writeRoot(outline)
        val info = objects.infoNumber ?: newNumber()
        writeObject(info, infoOf(marks.about))
        // Step 3: where each new part stands.
        writeTable(info)
        return output.readByteArray()
    }

    private fun newNumber(): Int = nextNumber++

    private fun writeObject(number: Int, content: String) {
        addresses[number] = output.size
        output.writeUtf8("$number 0 obj\n$content\nendobj\n")
    }

    private fun writeStream(number: Int, dictionary: String, content: ByteString) {
        addresses[number] = output.size
        output.writeUtf8("$number 0 obj\n<<$dictionary /Length ${content.size}>>\nstream\n")
        output.write(content).writeUtf8("\nendstream\nendobj\n")
    }

    /** The first page, drawn anew: the JPEG as it is, so it loses nothing and stays small. */
    private fun writeCover(cover: BookPicture) {
        val picture = newNumber()
        val look = "/Type /XObject /Subtype /Image /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode"
        writeStream(picture, "$look /Width ${cover.width} /Height ${cover.height}", cover.jpeg)
        val width = marks.pageHeight * cover.width / cover.height
        val left = (marks.pageWidth - width) / 2
        val drawing = newNumber()
        val lines = Buffer().writeUtf8("q $width 0 0 ${marks.pageHeight} $left 0 cm /Cover Do Q")
        writeStream(drawing, "", lines.readByteString())
        val page = pages.first()
        val parent = numberAfter(objects.dictionary(page), "/Parent") ?: unknownForm()
        val parts = "/Resources <</XObject <</Cover $picture 0 R>>>> /Contents $drawing 0 R"
        val size = "/MediaBox [0 0 ${marks.pageWidth} ${marks.pageHeight}]"
        writeObject(page, "<</Type /Page /Parent $parent 0 R $size $parts>>")
    }

    /** The links, each on its page. */
    private fun writeLinks() {
        for ((page, links) in marks.links.groupBy { it.place.page }) {
            val numbers = links.map { link -> newNumber().also { writeObject(it, linkContent(link)) } }
            val list = numbers.joinToString(" ", prefix = "/Annots [", postfix = "]") { "$it 0 R" }
            writeObject(pages[page], withParts(objects.dictionary(pages[page]), list))
        }
    }

    private fun linkContent(link: PdfLink): String {
        val place = link.place
        // A PDF counts from the bottom of the page.
        val box = "/Rect [${place.left} ${fromBottom(place.bottom)} ${place.right} ${fromBottom(place.top)}]"
        val goesTo = when {
            link.chapter != null -> "/Dest ${destination(marks.chapters[link.chapter])}"
            else -> "/A <</S /URI /URI ${plainText(link.address.orEmpty())}>>"
        }
        return "<</Type /Annot /Subtype /Link /Border [0 0 0] $box $goesTo>>"
    }

    private fun fromBottom(fromTop: Float): Float = marks.pageHeight - fromTop

    private fun destination(chapter: PdfChapterStart): String =
        "[${pages[chapter.page]} 0 R /XYZ null ${fromBottom(chapter.top)} null]"

    /** The list of chapters beside the pages; answers its object, or null for a book without chapters. */
    private fun writeChapterList(): Int? {
        if (marks.chapters.isEmpty()) return null
        val list = newNumber()
        val numbers = marks.chapters.map { newNumber() }
        marks.chapters.forEachIndexed { index, chapter ->
            val before = numbers.getOrNull(index - 1)?.let { " /Prev $it 0 R" }.orEmpty()
            val after = numbers.getOrNull(index + 1)?.let { " /Next $it 0 R" }.orEmpty()
            val name = "/Title ${anyText(chapter.name)} /Parent $list 0 R"
            writeObject(numbers[index], "<<$name$before$after /Dest ${destination(chapter)}>>")
        }
        writeObject(list, "<</Type /Outlines /First ${numbers.first()} 0 R /Last ${numbers.last()} 0 R /Count ${numbers.size}>>")
        return list
    }

    /** The object everything hangs from, with the language, so a screen reader picks the right voice. */
    private fun writeRoot(outline: Int?) {
        val list = outline?.let { "/Outlines $it 0 R " }.orEmpty()
        val language = "/Lang ${plainText(marks.about.languageCode)} /ViewerPreferences <</DisplayDocTitle true>>"
        writeObject(objects.rootNumber, withParts(objects.dictionary(objects.rootNumber), list + language))
    }

    /** The second table, which points back to the phone's own. */
    private fun writeTable(info: Int) {
        val start = output.size
        output.writeUtf8("xref\n")
        for ((number, address) in addresses.entries.sortedBy { it.key }) {
            output.writeUtf8("$number 1\n${address.toString().padStart(ADDRESS_DIGITS, '0')} 00000 n \n")
        }
        val roots = "/Root ${objects.rootNumber} 0 R /Info $info 0 R"
        output.writeUtf8("trailer\n<</Size $nextNumber $roots /Prev ${objects.tableAddress}>>\n")
        output.writeUtf8("startxref\n$start\n%%EOF\n")
    }
}

/** The dates have only the day the text changed, never the day of the download. */
private fun infoOf(about: PdfAbout): String {
    val day = plainText("D:" + about.changedAt.take(DAY_LENGTH).filter(Char::isDigit))
    val names = "/Title ${anyText(about.title)} /Author ${anyText(about.author)} /Creator ${anyText(about.maker)}"
    return "<<$names /CreationDate $day /ModDate $day>>"
}

/** A dictionary with more in it. */
private fun withParts(dictionary: String, parts: String): String = "<<$parts ${dictionary.removePrefix("<<")}"

/** Text in any script: UTF-16 with its mark, written as hexadecimal digits, so nothing needs a backslash. */
@OptIn(ExperimentalStdlibApi::class)
private fun anyText(text: String): String =
    text.map { it.code.toShort().toHexString(HexFormat.UpperCase) }.joinToString("", prefix = "<FEFF", postfix = ">")

/** An address, a date or a language code, as hexadecimal digits too. */
@OptIn(ExperimentalStdlibApi::class)
private fun plainText(text: String): String = "<${text.encodeToByteArray().toHexString(HexFormat.UpperCase)}>"
