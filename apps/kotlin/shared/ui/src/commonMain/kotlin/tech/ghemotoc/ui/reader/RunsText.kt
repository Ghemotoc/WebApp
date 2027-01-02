/*
 * Draws the runs of one paragraph: bold, italic, links and footnote marks (APPS-HUB-3; boards B02
 * and B15).
 * Who calls it: ChapterText, PlayText, PlaySounds, PoemText and ScriptText.
 * What it calls next: the phone's browser for a link; onFootnote for a mark.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.BaselineShift
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.em
import tech.ghemotoc.core.rules.hasItalics
import tech.ghemotoc.data.ReadingSettings
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.reading.paperColours
import tech.ghemotoc.ui.reading.plainTextStyle
import tech.ghemotoc.ui.reading.readingColumn
import tech.ghemotoc.ui.reading.readingTextStyle
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A footnote mark's size beside the words. */
private const val MARK_SIZE = 0.65

/** What a footnote mark's link is called, before its number. The mark is no word of the text. */
internal const val FOOTNOTE_TAG = "footnote-"

/**
 * How a chapter's words look and what a tap in the text does.
 *
 * @property body the ordinary paragraph.
 * @property plain a recipe's and a guide's words: the interface's own font, one step smaller than the story text.
 * @property column the widest a line gets.
 * @property onFootnote opens a footnote.
 * @property onReportPicture reports a picture, or null on the writer's own chapter.
 */
class TextLook(
    val body: TextStyle,
    val plain: TextStyle,
    val column: Dp,
    val onFootnote: (TextRun.Footnote) -> Unit,
    val onReportPicture: ((ChapterPart.Picture) -> Unit)?,
) {
    /** A style [times] the size of the body, its line in step. */
    fun scaled(times: Float, weight: FontWeight = FontWeight.Normal): TextStyle =
        body.copy(fontSize = body.fontSize * times, lineHeight = body.lineHeight * times, fontWeight = weight)
}

/** The look for the reader's settings, in the story's own language, so its letters are drawn right. */
@Composable
internal fun textLook(
    settings: ReadingSettings,
    languageCode: String,
    onFootnote: (TextRun.Footnote) -> Unit,
    onReportPicture: ((ChapterPart.Picture) -> Unit)?,
): TextLook {
    val window = windowSize()
    val style = readingTextStyle(settings, window).copy(color = paperColours(settings.paper).words)
    val plain = plainTextStyle(style, settings, window)
    return TextLook(
        style.inLanguage(languageCode),
        plain.inLanguage(languageCode),
        readingColumn(settings),
        onFootnote,
        onReportPicture,
    )
}

/**
 * How one text on the screen says where it stands.
 *
 * @property modifier for the text itself.
 * @property onLaidOut told where its characters are.
 */
class TextPlace(val modifier: Modifier = Modifier, val onLaidOut: (TextLayoutResult) -> Unit = { })

/**
 * What notes and selecting add to a paragraph (S1-E16-36).
 *
 * @property modifier for the whole part: what a finger and a screen reader can do with it.
 * @property words chosen by readers, a line each, which are underlined.
 * @property placeOf what the text on each line of the part needs; a paragraph has only line 0.
 */
class TextMarks(
    val modifier: Modifier = Modifier,
    val words: List<String> = emptyList(),
    val placeOf: (line: Int) -> TextPlace = { TextPlace() },
)

/** Text that is only read. */
val NoMarks = TextMarks()

/**
 * One paragraph.
 *
 * @param joinsLines true for prose, where the writer's single new lines are only spaces.
 * @param marks of the whole part; its modifier belongs to whoever draws the part.
 * @param line which text of the part this is, from 0.
 */
@Composable
fun RunsText(
    runs: List<TextRun>,
    look: TextLook,
    modifier: Modifier = Modifier,
    style: TextStyle = look.body,
    joinsLines: Boolean = true,
    marks: TextMarks = NoMarks,
    line: Int = 0,
) {
    val words = styledWords(runs, look, GhemotocTokens.colors.link.let(::linkStyles), GhemotocTokens.fonts.body, joinsLines)
    val place = marks.placeOf(line)
    Text(words.underlining(marks.words), modifier.then(place.modifier), style = style, onTextLayout = place.onLaidOut)
}

/** These words with a line under each of the [chosen] ones that is in them. */
private fun AnnotatedString.underlining(chosen: List<String>): AnnotatedString {
    val places = chosen.map { it to text.indexOf(it) }.filter { (words, start) -> words.isNotBlank() && start >= 0 }
    if (places.isEmpty()) return this
    return buildAnnotatedString {
        append(this@underlining)
        places.forEach { (words, start) ->
            addStyle(SpanStyle(textDecoration = TextDecoration.Underline), start, start + words.length)
        }
    }
}

/** Links are underlined as well as coloured, so colour is never the only sign (WCAG 1.4.1). */
private fun linkStyles(colour: Color) =
    TextLinkStyles(SpanStyle(color = colour, textDecoration = TextDecoration.Underline))

/** The runs as one text, so it wraps, and is read out, as a sentence. */
private fun styledWords(
    runs: List<TextRun>,
    look: TextLook,
    links: TextLinkStyles,
    markFont: FontFamily,
    joinsLines: Boolean,
): AnnotatedString = buildAnnotatedString {
    for (run in runs) {
        when (run) {
            is TextRun.Words -> {
                val text = if (joinsLines) run.text.replace('\n', ' ') else run.text
                val style = SpanStyle(
                    fontWeight = if (run.isBold) FontWeight.SemiBold else null,
                    fontStyle = if (run.isItalic && hasItalics(run.text)) FontStyle.Italic else null,
                    textDecoration = if (run.isCrossedOut) TextDecoration.LineThrough else null,
                )
                withStyle(style) {
                    if (run.link == null) append(text) else withLink(LinkAnnotation.Url(run.link, links)) { append(text) }
                }
            }
            TextRun.LineBreak -> append('\n')
            is TextRun.Footnote -> {
                val mark = links.style!!.copy(
                    fontFamily = markFont,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = MARK_SIZE.em,
                    baselineShift = BaselineShift.Superscript,
                    textDecoration = TextDecoration.None,
                )
                val open = LinkAnnotation.Clickable("$FOOTNOTE_TAG${run.number}", TextLinkStyles(mark)) { look.onFootnote(run) }
                // The thin space keeps the mark off the word and gives the finger a little more to hit.
                withLink(open) { append("\u2009${run.number}\u2009") }
            }
        }
    }
}
