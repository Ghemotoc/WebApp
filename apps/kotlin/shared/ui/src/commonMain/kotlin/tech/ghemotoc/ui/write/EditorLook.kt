/*
 * Draws the editor's text with its looks: bold, italic, headings, quotes, links, numbered footnotes
 * and the parts of a play (S1-E16-13, S1-E16-43).
 * Who calls it: EditorPaper for its fields, CompareVersions for the two texts.
 * What it calls next: nothing.
 *
 * A few signs look different on screen than in the text: a footnote shows its number, and a play's
 * line stands right under its name. [DrawnText] remembers which place on screen is which place in
 * the text, so the cursor lands where the writer taps.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.ParagraphStyle
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.OffsetMapping
import androidx.compose.ui.text.input.TransformedText
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.BaselineShift
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.TextUnit
import tech.ghemotoc.core.rules.hasItalics
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.theme.GhemotocTokens
import tech.ghemotoc.ui.theme.LocalGhemotocFonts

/** A footnote in a part the app only shows. */
private const val FOOTNOTE_MARK = "†"

private const val HEADING_SIZE = 1.2f
private const val SMALL_HEADING_SIZE = 1.05f

/** A character's name beside the words of the line, as in the reader (PlayText.kt). */
private const val NAME_SIZE = 0.78f
private const val NOTE_SIZE = 0.7f

/** Holds the place of an empty paragraph after a centered heading; it has no width. */
private const val EMPTY_LINE = "\u200B"

/** The colours and sizes of the text. @property size the size of ordinary words. @property nameFont the font of a play's names. */
data class EditorInk(
    val size: TextUnit,
    val link: Color,
    val heading: Color,
    val meta: Color,
    val nameFont: FontFamily,
)

/** The page's colours for text of [size]. */
@Composable
internal fun editorInk(size: TextUnit): EditorInk {
    val colors = GhemotocTokens.colors
    return EditorInk(size, link = colors.link, heading = colors.heading, meta = colors.meta, nameFont = LocalGhemotocFonts.current.body)
}

/** How a field draws [text]. @param firstNote the number of the first footnote in it. */
internal class EditorLook(private val text: EditorText, layout: WritingLayout, ink: EditorInk, firstNote: Int) :
    VisualTransformation {
    private val drawn by lazy { DrawnText(text, layout, ink, firstNote) }

    override fun filter(text: AnnotatedString): TransformedText {
        // The keyboard may already hold the next text while this one is drawn; it comes right in the next frame.
        if (text.text != this.text.text) return TransformedText(text, OffsetMapping.Identity)
        return TransformedText(drawn.words, drawn)
    }
}

/** [text] as it stands on screen, and the way between the places in both. */
class DrawnText(text: EditorText, layout: WritingLayout, ink: EditorInk, firstNote: Int) : OffsetMapping {
    /** Where each place of the text is on screen. */
    private val onScreen = IntArray(text.text.length + 1)

    /** Where each place on screen is in the text. */
    private val inText: IntArray

    /** What is on screen. */
    val words: AnnotatedString

    init {
        val changed = signsOf(text.text, firstNote) + if (layout == WritingLayout.Play) playSpaces(text) else emptyMap()
        val shown = StringBuilder()
        for (index in text.text.indices) {
            onScreen[index] = shown.length
            val sign = changed[index]
            if (sign == null) shown.append(text.text[index]) else shown.append(sign)
        }
        onScreen[text.text.length] = shown.length
        inText = placesInText(shown.length)
        words = buildAnnotatedString {
            append(shown)
            addLooks(text, ink)
            if (layout == WritingLayout.Play) centerHeadings(text)
        }
    }

    override fun originalToTransformed(offset: Int): Int = onScreen[offset]

    override fun transformedToOriginal(offset: Int): Int = inText[offset]

    /** The way back; a place inside a footnote's number is the place after it. */
    private fun placesInText(length: Int): IntArray {
        val places = IntArray(length + 1)
        var next = 0
        for (place in onScreen.indices) {
            while (next < onScreen[place]) places[next++] = place
            // Of two places that fall together, the later one is where words can be typed.
            places[onScreen[place]] = place
            next = onScreen[place] + 1
        }
        return places
    }

    private fun AnnotatedString.Builder.addLooks(text: EditorText, ink: EditorInk) {
        var start = 0
        while (start < text.looks.size) {
            val look = text.looks[start]
            var end = start + 1
            while (end < text.looks.size && text.looks[end] == look) end++
            if (look != PlainLook) addStyle(styleOf(look, ink, hasItalics(text.text.substring(start, end))), onScreen[start], onScreen[end])
            start = end
        }
    }

    /** Acts and scenes stand in the middle, as they do for readers. */
    private fun AnnotatedString.Builder.centerHeadings(text: EditorText) {
        for (range in headingsOf(text)) {
            val end = minOf(range.last + 2, text.text.length)
            addStyle(ParagraphStyle(textAlign = TextAlign.Center), onScreen[range.first], onScreen[end])
        }
    }
}

/** The number each footnote shows, by its place. */
private fun signsOf(text: String, firstNote: Int): Map<Int, String> =
    text.indices.filter { text[it] == FOOTNOTE_SIGN }.withIndex().associate { (index, place) -> place to "${firstNote + index}" }

private fun headingsOf(text: EditorText): List<IntRange> = paragraphRanges(text.text).filter { text.looks[it.first].kind.isHeading }

/** The new lines a play shows differently, by their place. */
private fun playSpaces(text: EditorText): Map<Int, String> {
    val spaces = mutableMapOf<Int, String>()
    // A line stands right under its name.
    paragraphRanges(text.text).filter { text.looks[it.first].kind == ParagraphKind.Name }
        .map { it.last + PARAGRAPH_GAP.length }.filter { it < text.text.length }.forEach { spaces[it] = "" }
    // A centered paragraph brings a new line of its own on each side.
    for (heading in headingsOf(text)) {
        if (heading.first > 0) spaces[heading.first - 1] = ""
        val after = heading.last + PARAGRAPH_GAP.length
        if (after < text.text.length) spaces[after] = if (after == text.text.length - 1) EMPTY_LINE else ""
    }
    return spaces
}

/** @param canLean false for an alphabet without italics, such as Arabic or Chinese. */
private fun styleOf(look: CharacterLook, ink: EditorInk, canLean: Boolean): SpanStyle {
    val isHeading = look.kind.isHeading
    val isName = look.kind == ParagraphKind.Name
    return SpanStyle(
        color = colourOf(look, ink),
        fontWeight = if (look.isBold || isHeading || isName) FontWeight.SemiBold else null,
        // Italic inside a quote or a direction stands upright, as in print, so it still shows.
        fontStyle = if (canLean && look.isItalic != isLeaningKind(look.kind)) FontStyle.Italic else null,
        fontFamily = if (isName) ink.nameFont else null,
        textDecoration = if (look.link != null) TextDecoration.Underline else null,
        baselineShift = if (look.note != null) BaselineShift.Superscript else null,
        fontSize = if (look.note != null) ink.size * NOTE_SIZE else sizeOf(look.kind, ink.size),
    )
}

/** A quote and a stage direction lean by themselves. */
private fun isLeaningKind(kind: ParagraphKind): Boolean = kind == ParagraphKind.Quote || kind == ParagraphKind.Direction

private fun colourOf(look: CharacterLook, ink: EditorInk): Color = when {
    look.link != null || look.note != null -> ink.link
    look.kind == ParagraphKind.Name -> ink.heading
    look.kind == ParagraphKind.Direction -> ink.meta
    else -> Color.Unspecified
}

private fun sizeOf(kind: ParagraphKind, size: TextUnit): TextUnit = when (kind) {
    ParagraphKind.Heading -> size * HEADING_SIZE
    ParagraphKind.SmallHeading -> size * SMALL_HEADING_SIZE
    ParagraphKind.Name -> size * NAME_SIZE
    else -> TextUnit.Unspecified
}

/** What a part the app can't change says, as plain lines: a list's items, a picture's description, a card's title. */
internal fun plainLinesOf(markdown: String): String = chapterParts(markdown).flatMap { linesOf(it) }.joinToString("\n")

private fun linesOf(part: ChapterPart): List<String> = when (part) {
    is ChapterPart.Paragraph -> listOf(wordsOf(part.runs))
    is ChapterPart.Heading -> listOf(wordsOf(part.runs))
    is ChapterPart.Quote -> part.parts.flatMap { linesOf(it) }
    is ChapterPart.ItemList -> part.items.map { item -> "• " + item.flatMap { linesOf(it) }.joinToString(" ") }
    is ChapterPart.Picture -> listOf(part.description).filter { it.isNotBlank() }
    ChapterPart.SceneBreak -> listOf(SCENE_BREAK)
    is ChapterPart.Card -> listOf(part.title).filter { it.isNotBlank() }
    is LayoutRow -> listOf(part.words)
}

private fun wordsOf(runs: List<TextRun>): String = runs.joinToString("") { run ->
    when (run) {
        is TextRun.Words -> run.text
        TextRun.LineBreak -> "\n"
        is TextRun.Footnote -> FOOTNOTE_MARK
    }
}
