/*
 * Android's paper for a book's PDF (S1-E16-32): StaticLayout breaks the lines and PdfDocument
 * keeps them as letters, so the text can be searched, copied and read aloud.
 * Who calls it: ClassicBookMaker, through newPdfPaper().
 * What it calls next: Android's text and PDF classes. finishPdf() adds what PdfDocument can't.
 */
package tech.ghemotoc.ui.bookfile.pdf

import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.fonts.FontFamily
import android.graphics.fonts.FontStyle
import android.graphics.pdf.PdfDocument
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import androidx.annotation.RequiresApi
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.util.Locale
import kotlin.math.ceil
import okio.ByteString

/**
 * Android measures lines in whole pixels, so a point is drawn as several of them: with one pixel a
 * point, every line would be up to half a point off.
 */
internal const val PIXELS_PER_POINT = 8f

internal actual fun newPdfPaper(fonts: PdfFonts, sheet: PdfSheet): PdfPaper =
    AndroidPdfPaper(BookTypefaces(fonts), PdfDocumentPages(sheet.width, sheet.height))

/** Where the pages go: into a PDF, or into pictures in a test. */
interface AndroidPdfPages {
    fun startPage(): Canvas

    fun endPage()

    fun finish(): ByteArray

    fun close()
}

/** The pages of Android's own PDF maker, [width] by [height] points. */
private class PdfDocumentPages(private val width: Float, private val height: Float) : AndroidPdfPages {
    private val document = PdfDocument()
    private var page: PdfDocument.Page? = null
    private var pageNumber = 0

    override fun startPage(): Canvas {
        // PdfDocument takes whole points only, so the page is a fraction of a point larger.
        val info = PdfDocument.PageInfo.Builder(ceil(width).toInt(), ceil(height).toInt(), ++pageNumber).create()
        return document.startPage(info).also { page = it }.canvas
    }

    override fun endPage() {
        document.finishPage(page)
        page = null
    }

    override fun finish(): ByteArray = ByteArrayOutputStream().also(document::writeTo).toByteArray()

    override fun close() {
        // Closing with an open page fails, and a stop can come in the middle of one.
        if (page != null) endPage()
        document.close()
    }
}

/** Literata's three files, each followed by the phone's own fonts for the letters it doesn't have. */
class BookTypefaces(fonts: PdfFonts) {
    internal val regular = typefaceOf(fonts.regular)
    internal val semibold = typefaceOf(fonts.semibold, isBold = true)
    internal val italic = typefaceOf(fonts.italic)

    /** The family has no bold italic, so bold wins, as on the website. */
    internal fun typefaceFor(isBold: Boolean, isItalic: Boolean): Typeface = when {
        isBold -> semibold
        isItalic -> italic
        else -> regular
    }
}

private fun typefaceOf(font: ByteArray, isBold: Boolean = false): Typeface =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) typefaceWithSerifs(font, isBold) else typefaceFromFile(font)

/** From Android 10 the letters Literata doesn't have come from the phone's serif fonts first. */
@RequiresApi(Build.VERSION_CODES.Q)
private fun typefaceWithSerifs(font: ByteArray, isBold: Boolean): Typeface {
    val bytes = ByteBuffer.allocateDirect(font.size).put(font)
    bytes.rewind()
    val family = FontFamily.Builder(Font.Builder(bytes).build()).build()
    // The phone's own fonts take their weight from the typeface, not from Literata's file.
    val weight = if (isBold) FontStyle.FONT_WEIGHT_SEMI_BOLD else FontStyle.FONT_WEIGHT_NORMAL
    val style = FontStyle(weight, FontStyle.FONT_SLANT_UPRIGHT)
    return Typeface.CustomFallbackBuilder(family).setStyle(style).setSystemFallback("serif").build()
}

/**
 * Before Android 10 a font has to be a file, which is only needed until it is read.
 *
 * Asked for as upright, the italic font stays italic and the phone's own fonts stay upright. Else
 * Android slants their letters itself, and Android 8 puts slanted words in the wrong place in a PDF.
 */
private fun typefaceFromFile(font: ByteArray): Typeface {
    val file = File.createTempFile("book", ".ttf")
    try {
        file.writeBytes(font)
        val typeface = Typeface.createFromFile(file)
        return if (typeface.isItalic) Typeface.create(typeface, Typeface.NORMAL) else typeface
    } finally {
        file.delete()
    }
}

/** Breaks text into lines and draws them on [pages]. */
class AndroidPdfPaper(private val typefaces: BookTypefaces, private val pages: AndroidPdfPages) : PdfPaper {
    private var canvas: Canvas? = null
    private val letterPaint = TextPaint().apply { typeface = typefaces.regular }
    private val rulePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = PDF_RULE_THICKNESS }
    private val picturePaint = Paint(Paint.FILTER_BITMAP_FLAG)

    override fun linesOf(text: PdfText): PdfLines = androidLinesOf(text, typefaces)

    override fun hasLetter(letter: String): Boolean = letterPaint.hasGlyph(letter)

    override fun startPage() {
        canvas = pages.startPage()
    }

    override fun draw(lines: PdfLines, from: Int, until: Int, left: Float, top: Float) {
        val canvas = checkNotNull(canvas)
        val layout = (lines as AndroidPdfLines).layout
        val firstTop = layout.getLineTop(from)
        val state = canvas.save()
        canvas.translate(left, top)
        canvas.scale(1 / PIXELS_PER_POINT, 1 / PIXELS_PER_POINT)
        canvas.translate(0f, -firstTop.toFloat())
        if (until - from < layout.lineCount) {
            // The layout draws the lines it can see. One pixel less, or it also sees the next one.
            val bottom = layout.getLineTop(until) - 1
            canvas.clipRect(-SIDE_ROOM, firstTop + 1, layout.width + SIDE_ROOM, bottom)
        }
        layout.draw(canvas)
        canvas.restoreToCount(state)
    }

    override fun drawRule(left: Float, top: Float, width: Float) =
        checkNotNull(canvas).drawLine(left, top, left + width, top, rulePaint)

    override fun drawPicture(jpeg: ByteString, left: Float, top: Float, width: Float, height: Float) {
        val picture = BitmapFactory.decodeByteArray(jpeg.toByteArray(), 0, jpeg.size) ?: return
        checkNotNull(canvas).drawBitmap(picture, null, RectF(left, top, left + width, top + height), picturePaint)
        picture.recycle()
    }

    override fun drawSquare(left: Float, top: Float, side: Float, color: Color) =
        checkNotNull(canvas).drawRect(left, top, left + side, top + side, Paint().apply { this.color = color.toArgb() })

    override fun endPage() = pages.endPage()

    override fun finish(): ByteArray = pages.finish()

    override fun close() = pages.close()
}

/** Letters such as an italic "f" lean out of their line's box. */
private const val SIDE_ROOM = 100

/** A paragraph's lines; heights come in pixels and go out in points. */
internal class AndroidPdfLines(val layout: StaticLayout, private val addresses: List<LinkedStretch>) : PdfLines {
    override val lineCount: Int get() = layout.lineCount

    override fun topOf(line: Int): Float = (layout.getLineTop(line) + roomUnderLastLine(line)) / PIXELS_PER_POINT

    /** Android leaves out the room between lines after the last one; a page needs it there too. */
    private fun roomUnderLastLine(line: Int): Float {
        if (line < lineCount) return 0f
        return (layout.getLineBottom(line - 1) - layout.getLineTop(line - 1)) * (PDF_LINE_HEIGHT - 1)
    }

    override fun linkedWords(): List<PdfLinkedWords> = addresses.flatMap { stretch ->
        (layout.getLineForOffset(stretch.start)..layout.getLineForOffset(stretch.end - 1)).map { line ->
            val from = layout.getPrimaryHorizontal(maxOf(stretch.start, layout.getLineStart(line)))
            // At the end of a line Android answers for the start of the next one.
            val isWholeRest = stretch.end >= layout.getLineVisibleEnd(line)
            val to = if (isWholeRest) endOfLine(line) else layout.getPrimaryHorizontal(stretch.end)
            PdfLinkedWords(line, minOf(from, to) / PIXELS_PER_POINT, maxOf(from, to) / PIXELS_PER_POINT, stretch.address)
        }
    }

    private fun endOfLine(line: Int): Float =
        if (layout.getParagraphDirection(line) == Layout.DIR_RIGHT_TO_LEFT) layout.getLineLeft(line) else layout.getLineRight(line)
}

/** Breaks a paragraph into lines as Android's screens do. */
private fun androidLinesOf(text: PdfText, typefaces: BookTypefaces): AndroidPdfLines {
    val paint = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG).apply {
        hinting = Paint.HINTING_OFF
        textSize = text.size * PIXELS_PER_POINT
        typeface = typefaces.regular
        color = text.color.toArgb()
        // Chinese and Japanese share letters that each writes in its own form.
        textLocale = Locale.forLanguageTag(text.language.code)
    }
    val styled = styledText(text, typefaces)
    val layout = StaticLayout.Builder
        .obtain(styled.words, 0, styled.words.length, paint, (text.width * PIXELS_PER_POINT).toInt())
        .setIncludePad(false)
        .setLineSpacing(0f, PDF_LINE_HEIGHT)
        .setAlignment(text.align.onAndroid)
        .setTextDirection(if (text.language.isRightToLeft) TextDirectionHeuristics.RTL else TextDirectionHeuristics.LTR)
    // A line with letters from another font gets the room that font needs.
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) layout.setUseLineSpacingFromFallbacks(true)
    return AndroidPdfLines(layout.build(), styled.addresses)
}

private val PdfAlign.onAndroid: Layout.Alignment
    get() = when (this) {
        PdfAlign.START -> Layout.Alignment.ALIGN_NORMAL
        PdfAlign.CENTRE -> Layout.Alignment.ALIGN_CENTER
        PdfAlign.END -> Layout.Alignment.ALIGN_OPPOSITE
    }
