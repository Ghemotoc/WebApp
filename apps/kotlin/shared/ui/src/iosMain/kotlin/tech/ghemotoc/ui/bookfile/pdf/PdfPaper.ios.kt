/*
 * Apple's paper for a book's PDF (S1-E16-32): Core Text breaks the lines and Core Graphics keeps
 * them as letters, so the text can be searched, copied and read aloud.
 * Who calls it: ClassicBookMaker, through newPdfPaper().
 * What it calls next: Core Text and Core Graphics, which work away from the screen's own thread.
 */
@file:OptIn(ExperimentalForeignApi::class)

package tech.ghemotoc.ui.bookfile.pdf

import androidx.compose.ui.graphics.Color
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.convert
import kotlinx.cinterop.cValue
import kotlinx.cinterop.usePinned
import okio.ByteString
import platform.CoreFoundation.CFDataCreateMutable
import platform.CoreFoundation.CFDataGetBytePtr
import platform.CoreFoundation.CFDataGetLength
import platform.CoreFoundation.CFRelease
import platform.CoreGraphics.CGContextDrawImage
import platform.CoreGraphics.CGContextFillRect
import platform.CoreGraphics.CGContextRef
import platform.CoreGraphics.CGContextRelease
import platform.CoreGraphics.CGContextRestoreGState
import platform.CoreGraphics.CGContextSaveGState
import platform.CoreGraphics.CGContextSetLineWidth
import platform.CoreGraphics.CGContextAddLineToPoint
import platform.CoreGraphics.CGContextMoveToPoint
import platform.CoreGraphics.CGContextSetRGBFillColor
import platform.CoreGraphics.CGContextSetTextPosition
import platform.CoreGraphics.CGContextStrokePath
import platform.CoreGraphics.CGDataConsumerCreateWithCFData
import platform.CoreGraphics.CGDataConsumerRelease
import platform.CoreGraphics.CGPDFContextBeginPage
import platform.CoreGraphics.CGPDFContextClose
import platform.CoreGraphics.CGPDFContextCreate
import platform.CoreGraphics.CGPDFContextEndPage
import platform.CoreGraphics.CGRect
import platform.CoreText.CTLineDraw
import platform.UIKit.UIImage
import platform.posix.memcpy
import tech.ghemotoc.ui.platform.toAppleData

internal actual fun newPdfPaper(fonts: PdfFonts, sheet: PdfSheet): PdfPaper =
    ApplePdfPaper(BookAppleFonts(fonts), sheet.width, sheet.height)

/** Pages of [width] by [height] points. Core Graphics counts from the bottom of the page. */
private class ApplePdfPaper(
    private val fonts: BookAppleFonts,
    width: Float,
    private val height: Float,
) : PdfPaper {
    private val data = checkNotNull(CFDataCreateMutable(null, 0))
    private val consumer = CGDataConsumerCreateWithCFData(data)
    private val context: CGContextRef = checkNotNull(
        CGPDFContextCreate(consumer, pageBox(width, height), null),
    ) { "The phone can't write a PDF." }
    private var isPageOpen = false
    private var isClosed = false

    override fun linesOf(text: PdfText): PdfLines = appleLinesOf(text, fonts)

    override fun hasLetter(letter: String): Boolean = fonts.hasLetter(letter)

    override fun startPage() {
        CGPDFContextBeginPage(context, null)
        isPageOpen = true
    }

    override fun draw(lines: PdfLines, from: Int, until: Int, left: Float, top: Float) {
        lines as ApplePdfLines
        for (index in from..<until) {
            val line = lines.lines[index]
            val baseline = top + lines.topOf(index) - lines.topOf(from) + line.ascent
            CGContextSetTextPosition(context, (left + line.left).toDouble(), (height - baseline).toDouble())
            CTLineDraw(line.words, context)
        }
    }

    override fun drawRule(left: Float, top: Float, width: Float) {
        val place = (height - top).toDouble()
        CGContextSetLineWidth(context, PDF_RULE_THICKNESS.toDouble())
        CGContextMoveToPoint(context, left.toDouble(), place)
        CGContextAddLineToPoint(context, (left + width).toDouble(), place)
        CGContextStrokePath(context)
    }

    override fun drawPicture(jpeg: ByteString, left: Float, top: Float, width: Float, height: Float) {
        val picture = UIImage.imageWithData(jpeg.toByteArray().toAppleData())?.CGImage ?: return
        CGContextDrawImage(context, boxAt(left, top, width, height), picture)
    }

    override fun drawSquare(left: Float, top: Float, side: Float, color: Color) {
        CGContextSaveGState(context)
        CGContextSetRGBFillColor(context, color.red.toDouble(), color.green.toDouble(), color.blue.toDouble(), 1.0)
        CGContextFillRect(context, boxAt(left, top, side, side))
        CGContextRestoreGState(context)
    }

    private fun boxAt(left: Float, top: Float, width: Float, height: Float) = cValue<CGRect> {
        origin.x = left.toDouble()
        origin.y = (this@ApplePdfPaper.height - top - height).toDouble()
        size.width = width.toDouble()
        size.height = height.toDouble()
    }

    override fun endPage() {
        CGPDFContextEndPage(context)
        isPageOpen = false
    }

    override fun finish(): ByteArray {
        // The last parts of the file are written only when the context closes.
        CGPDFContextClose(context)
        isClosed = true
        val size = CFDataGetLength(data).toInt()
        val bytes = ByteArray(size)
        bytes.usePinned { memcpy(it.addressOf(0), CFDataGetBytePtr(data), size.convert()) }
        return bytes
    }

    override fun close() {
        if (isPageOpen) endPage()
        if (!isClosed) CGPDFContextClose(context)
        CGContextRelease(context)
        CGDataConsumerRelease(consumer)
        CFRelease(data)
        fonts.close()
    }
}

private fun pageBox(width: Float, height: Float) = cValue<CGRect> {
    origin.x = 0.0
    origin.y = 0.0
    size.width = width.toDouble()
    size.height = height.toDouble()
}
