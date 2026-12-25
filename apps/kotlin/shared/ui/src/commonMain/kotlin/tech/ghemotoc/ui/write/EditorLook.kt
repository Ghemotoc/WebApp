/*
 * Draws the editor's text with its looks: bold, italic, headings, quotes and links (S1-E16-13).
 * Who calls it: EditorPaper for its fields, CompareVersions for the two texts.
 * What it calls next: nothing.
 *
 * Every sign on screen stands for the same sign in the text, so the cursor needs no translation.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.lazy.items
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.OffsetMapping
import androidx.compose.ui.text.input.TransformedText
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.TextUnit
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts

/** What a footnote's place looks like. */
private const val FOOTNOTE_MARK = '†'

private const val HEADING_SIZE = 1.2f
private const val SMALL_HEADING_SIZE = 1.05f

/** How a field draws [text]. @property size the size of ordinary words. */
internal class EditorLook(private val text: EditorText, private val size: TextUnit, private val linkColour: Color) :
    VisualTransformation {
    private val styled by lazy { styledText(text, size, linkColour) }

    override fun filter(text: AnnotatedString): TransformedText {
        // The keyboard may already hold the next text while this one is drawn; it comes right in the next frame.
        val shown = if (text.length == styled.length) styled else text
        return TransformedText(shown, OffsetMapping.Identity)
    }
}

/** [text] with a style for each run of characters that look the same. */
internal fun styledText(text: EditorText, size: TextUnit, linkColour: Color): AnnotatedString = buildAnnotatedString {
    append(text.text.replace(FOOTNOTE_SIGN, FOOTNOTE_MARK))
    var start = 0
    while (start < text.looks.size) {
        val look = text.looks[start]
        var end = start + 1
        while (end < text.looks.size && text.looks[end] == look) end++
        if (look != PlainLook) addStyle(styleOf(look, size, linkColour), start, end)
        start = end
    }
}

private fun styleOf(look: CharacterLook, size: TextUnit, linkColour: Color): SpanStyle {
    val isHeading = look.kind == ParagraphKind.Heading || look.kind == ParagraphKind.SmallHeading
    return SpanStyle(
        color = if (look.link != null || look.note != null) linkColour else Color.Unspecified,
        fontWeight = if (look.isBold || isHeading) FontWeight.SemiBold else null,
        // Italic inside a quote stands upright, as in print, so it still shows.
        fontStyle = if (look.isItalic != (look.kind == ParagraphKind.Quote)) FontStyle.Italic else null,
        textDecoration = if (look.link != null) TextDecoration.Underline else null,
        fontSize = when (look.kind) {
            ParagraphKind.Heading -> size * HEADING_SIZE
            ParagraphKind.SmallHeading -> size * SMALL_HEADING_SIZE
            ParagraphKind.Body, ParagraphKind.Quote -> TextUnit.Unspecified
        },
    )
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
        is TextRun.Footnote -> FOOTNOTE_MARK.toString()
    }
}
