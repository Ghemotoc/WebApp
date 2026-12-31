/*
 * Breaks a PDF paragraph into lines with Core Text (S1-E16-32).
 * Who calls it: PdfPaper.ios.kt.
 * What it calls next: AppleText.kt for the words' looks, and Core Text.
 */
@file:OptIn(ExperimentalForeignApi::class)

package tech.ghemotoc.ui.bookfile.pdf

import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.alloc
import kotlinx.cinterop.memScoped
import kotlinx.cinterop.ptr
import kotlinx.cinterop.value
import kotlin.experimental.ExperimentalNativeApi
import kotlin.native.ref.createCleaner
import platform.CoreFoundation.CFRangeMake
import platform.CoreFoundation.CFRelease
import platform.CoreGraphics.CGFloatVar
import platform.CoreText.CTLineGetOffsetForStringIndex
import platform.CoreText.CTLineGetTrailingWhitespaceWidth
import platform.CoreText.CTLineGetTypographicBounds
import platform.CoreText.CTLineRef
import platform.CoreText.CTTypesetterCreateLine
import platform.CoreText.CTTypesetterCreateWithAttributedString
import platform.CoreText.CTTypesetterRef
import platform.CoreText.CTTypesetterSuggestLineBreak

/** One line: its letters from [start] to [end], where it starts and how tall it is. */
internal class AppleLine(
    val words: CTLineRef,
    val start: Int,
    val end: Int,
    val left: Float,
    val ascent: Float,
    val height: Float,
)

/** A paragraph's lines. Core Text's lines are given back when nobody holds the paragraph any more. */
internal class ApplePdfLines(val lines: List<AppleLine>, private val addresses: List<AppleLink>) : PdfLines {
    private val tops = lines.runningFold(0f) { top, line -> top + line.height }

    @OptIn(ExperimentalNativeApi::class)
    @Suppress("unused")
    private val cleaner = createCleaner(lines.map { it.words }) { words -> words.forEach { CFRelease(it) } }

    override val lineCount: Int get() = lines.size

    override fun topOf(line: Int): Float = tops[line]

    override fun linkedWords(): List<PdfLinkedWords> = addresses.flatMap { link ->
        lines.withIndex().filter { (_, line) -> link.start < line.end && link.end > line.start }.map { (index, line) ->
            val from = line.placeOf(maxOf(link.start, line.start))
            val to = line.placeOf(minOf(link.end, line.end))
            PdfLinkedWords(index, minOf(from, to), maxOf(from, to), link.address)
        }
    }
}

/** Where a letter stands, from the left side of the paragraph. */
private fun AppleLine.placeOf(letter: Int): Float =
    left + CTLineGetOffsetForStringIndex(words, letter.toLong(), null).toFloat()

/** Breaks a paragraph into lines as an iPhone's screens do. */
internal fun appleLinesOf(text: PdfText, fonts: BookAppleFonts): ApplePdfLines {
    val styled = appleText(text, fonts)
    val typesetter = checkNotNull(CTTypesetterCreateWithAttributedString(styled.words))
    try {
        val lines = mutableListOf<AppleLine>()
        var start = 0
        while (start < styled.length) {
            val indent = if (start == 0) text.firstIndent else text.otherIndent
            val length = CTTypesetterSuggestLineBreak(typesetter, start.toLong(), (text.width - indent).toDouble()).toInt()
            // One letter at least, or a letter wider than the page would never end.
            val end = start + length.coerceAtLeast(1)
            lines += lineOf(typesetter, start, end, indent, text)
            start = end
        }
        return ApplePdfLines(lines, styled.links)
    } finally {
        CFRelease(typesetter)
        CFRelease(styled.words)
    }
}

private fun lineOf(typesetter: CTTypesetterRef, start: Int, end: Int, indent: Float, text: PdfText): AppleLine = memScoped {
    val words = checkNotNull(CTTypesetterCreateLine(typesetter, CFRangeMake(start.toLong(), (end - start).toLong())))
    val ascent = alloc<CGFloatVar>()
    val descent = alloc<CGFloatVar>()
    val leading = alloc<CGFloatVar>()
    val fullWidth = CTLineGetTypographicBounds(words, ascent.ptr, descent.ptr, leading.ptr)
    val spaceAtEnd = CTLineGetTrailingWhitespaceWidth(words)
    val width = (fullWidth - spaceAtEnd).toFloat()
    val isAtRight = (text.align == PdfAlign.START) == text.language.isRightToLeft
    val left = when {
        text.align == PdfAlign.CENTRE -> (text.width - width) / 2
        isAtRight -> text.width - indent - width
        else -> indent
    }
    // The space at the end of a right-to-left line stands at its left, before the first drawn letter.
    val drawnFrom = if (text.language.isRightToLeft) left - spaceAtEnd.toFloat() else left
    val height = (ascent.value + descent.value + leading.value).toFloat() * PDF_LINE_HEIGHT
    AppleLine(words, start, end, drawnFrom, ascent.value.toFloat(), height)
}
