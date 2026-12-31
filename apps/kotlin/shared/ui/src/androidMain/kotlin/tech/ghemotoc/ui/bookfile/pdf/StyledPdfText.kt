/*
 * A PDF paragraph as Android wants it: its words with their looks on top (S1-E16-32).
 * Who calls it: PdfPaper.android.kt.
 * What it calls next: Android's text spans.
 */
package tech.ghemotoc.ui.bookfile.pdf

import android.graphics.Typeface
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.TextPaint
import android.text.style.LeadingMarginSpan
import android.text.style.MetricAffectingSpan
import androidx.compose.ui.graphics.toArgb
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.theme.GhemotocLightColors
import kotlin.math.roundToInt

/** Words that open an address. */
internal class LinkedStretch(val start: Int, val end: Int, val address: String)

/** A paragraph's words with their looks, and its links. */
internal class StyledPdfText(val words: CharSequence, val addresses: List<LinkedStretch>)

/** Puts the runs of a paragraph one after another, each with its look. */
internal fun styledText(text: PdfText, typefaces: BookTypefaces): StyledPdfText {
    val words = SpannableStringBuilder()
    val addresses = mutableListOf<LinkedStretch>()
    for (run in text.runs) {
        val clean = cleanForPdf(run.text)
        if (clean.isEmpty()) continue
        val start = words.length
        words.append(clean)
        words.setSpan(RunLook(run, typefaces.typefaceFor(run.isBold, run.isItalic)), start, words.length, SPAN_FLAGS)
        run.link?.let { addresses += LinkedStretch(start, words.length, it) }
    }
    addIndents(words, text)
    return StyledPdfText(words, addresses)
}

private const val SPAN_FLAGS = Spanned.SPAN_EXCLUSIVE_EXCLUSIVE

/** Android starts a new paragraph after each "\n", so only the first one gets the first line's indent. */
private fun addIndents(words: SpannableStringBuilder, text: PdfText) {
    val first = (text.firstIndent * PIXELS_PER_POINT).roundToInt()
    val others = (text.otherIndent * PIXELS_PER_POINT).roundToInt()
    if (first == 0 && others == 0) return
    val firstEnd = words.indexOf("\n").let { if (it < 0) words.length else it + 1 }
    words.setSpan(LeadingMarginSpan.Standard(first, others), 0, firstEnd, SPAN_FLAGS)
    if (firstEnd < words.length) {
        words.setSpan(LeadingMarginSpan.Standard(others, others), firstEnd, words.length, SPAN_FLAGS)
    }
}

/** The font, size and color of one run. */
private class RunLook(private val run: BookRun, private val typeface: Typeface) : MetricAffectingSpan() {
    override fun updateMeasureState(paint: TextPaint) {
        paint.typeface = typeface
        if (run.noteNumber != null) {
            paint.baselineShift += (paint.ascent() * RAISED_NUMBER_LIFT).roundToInt()
            paint.textSize *= RAISED_NUMBER_SIZE
        }
    }

    override fun updateDrawState(paint: TextPaint) {
        updateMeasureState(paint)
        if (run.link != null) paint.color = GhemotocLightColors.link.toArgb()
    }
}
