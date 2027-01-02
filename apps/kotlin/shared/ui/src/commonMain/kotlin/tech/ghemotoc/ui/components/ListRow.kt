/*
 * The one row every list is made of (S1-E16-17a; Sasha's rules of 23 Dec 2026).
 * Who calls it: StoryRow, TitleRow, ChapterRow, PersonRow and SettingRow, which only say what
 * goes in it. A screen uses one of those, never a row of its own.
 * What it calls next: whatever the screen passes as onOpen.
 *
 * What it holds: something small in front, a title, a line under it, and at the end one short
 * fact, a button or an arrow. With large text the fact goes under the words.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import org.jetbrains.compose.resources.stringResource
import androidx.compose.ui.unit.Dp
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.messages__list__new
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A title takes two lines, then "…"; with large text it takes as many as it needs. */
private const val TITLE_LINES = 2

/**
 * The short fact at a row's end, such as "4 h".
 *
 * @property spoken the same in full words for screen readers, such as "4 hours ago".
 */
class RowEnd(val text: String, val spoken: String = text)

/** False for the last row of a list, which has no line under it (Sasha's rules, 23 Dec 2026). */
internal val LocalHasLineUnder = compositionLocalOf { true }

/** The last row of a short group that isn't drawn with pageRows: no line under it. */
@Composable
internal fun LastRow(row: @Composable () -> Unit) = CompositionLocalProvider(LocalHasLineUnder provides false, content = row)

/**
 * How the words of a row look.
 *
 * @property line the text under the title.
 * @property linesUnder how many lines that text may take.
 * @property titleLines the same for the title; with large text it always takes what it needs.
 */
internal class RowLook(
    val title: TextStyle,
    val color: Color,
    val line: TextStyle,
    val linesUnder: Int = Int.MAX_VALUE,
    val titleLines: Int = TITLE_LINES,
)

/** A story, a chapter or a person: the title in the heading font and color. */
@Composable
internal fun titleLook(title: TextStyle = GhemotocText.titleRow, linesUnder: Int = Int.MAX_VALUE, titleLines: Int = TITLE_LINES) =
    RowLook(title, GhemotocTokens.colors.heading, GhemotocText.meta, linesUnder, titleLines)

/**
 * The row, with a fine line under it unless it is a list's last (LocalHasLineUnder).
 *
 * @param line the facts under the title, or null for a row of one line.
 * @param onOpen what a tap on the row does, or null for a row that opens nothing.
 * @param isNew puts a bold "New" before the line, for something the reader hasn't opened.
 * @param marked words of [line] to draw in bold: what a search looked for.
 * @param before stands in front of the words, such as a person's circle.
 * @param after stands at the very end, such as a button or the arrow.
 * @param under stands under the line, such as a category with its color.
 * @param lineStart where the line under the row starts: beside a tile it starts under the words, and
 *   at the largest text the tile stands level with the first line of the name.
 */
@Composable
internal fun ListRow(
    title: String,
    line: String?,
    look: RowLook,
    onOpen: (() -> Unit)?,
    modifier: Modifier = Modifier,
    end: RowEnd? = null,
    isNew: Boolean = false,
    marked: String? = null,
    before: @Composable () -> Unit = {},
    after: @Composable () -> Unit = {},
    lineStart: Dp = GhemotocSpace.none,
    under: @Composable () -> Unit = {},
) {
    val isLarge = hasLargeText()
    val tap = if (onOpen == null) Modifier else Modifier.clickable(role = Role.Button, onClick = onOpen)
    // Beside its open page the row is marked, and a screen reader says that it is selected.
    val isOpen = LocalIsOpenRow.current
    val mark = if (isOpen) Modifier.openRowMark().semantics { selected = true } else Modifier
    val height = if (line.isNullOrBlank() && !isNew) GhemotocSize.rowShort else GhemotocSize.row
    Column(modifier.fillMaxWidth().then(mark).then(tap)) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = height).padding(vertical = GhemotocSpace.rowEnds),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium),
            verticalAlignment = if (isLarge && lineStart > GhemotocSpace.none) Alignment.Top else Alignment.CenterVertically,
        ) {
            before()
            Column(Modifier.weight(1f)) {
                RowWords(title, line?.let { boldWhere(it, marked) }, look, isLarge, isNew)
                under()
                if (isLarge && end != null) EndFact(end)
            }
            if (!isLarge && end != null) EndFact(end)
            after()
        }
        if (LocalHasLineUnder.current && !isOpen) HorizontalDivider(Modifier.padding(start = lineStart), color = GhemotocTokens.colors.border)
    }
}

/** The title and the line under it. */
@Composable
private fun RowWords(title: String, line: AnnotatedString?, look: RowLook, isLarge: Boolean, isNew: Boolean) {
    Text(
        title,
        // The whole width, so that a title in Arabic or Hebrew starts at the right.
        Modifier.fillMaxWidth(),
        style = look.title,
        color = look.color,
        // Cut text keeps its whole wording for screen readers.
        maxLines = if (isLarge) Int.MAX_VALUE else look.titleLines,
        overflow = TextOverflow.Ellipsis,
    )
    if (line.isNullOrBlank() && !isNew) return
    val facts = if (isNew) newLine(line) else line ?: AnnotatedString("")
    FactsText(facts, style = look.line, color = GhemotocTokens.colors.meta, maxLines = look.linesUnder)
}

/** "New · The Salt Mine Choir", with "New" in bold. */
@Composable
private fun newLine(line: AnnotatedString?): AnnotatedString {
    val new = stringResource(Res.string.messages__list__new)
    return buildAnnotatedString {
        withStyle(boldInLine()) { append(new) }
        if (line.isNullOrBlank()) return@buildAnnotatedString
        append(FACT_DOT)
        append(line)
    }
}

/** The [line] with every [marked] in bold, whatever its capitals. */
@Composable
private fun boldWhere(line: String, marked: String?): AnnotatedString {
    if (marked.isNullOrBlank()) return AnnotatedString(line)
    val bold = boldInLine()
    return buildAnnotatedString {
        append(line)
        Regex(Regex.escape(marked), RegexOption.IGNORE_CASE).findAll(line).forEach {
            addStyle(bold, it.range.first, it.range.last + 1)
        }
    }
}

/** Bold words in a quiet line. */
@Composable
private fun boldInLine() = SpanStyle(color = GhemotocTokens.colors.ink, fontWeight = FontWeight.SemiBold)

/** The fact; a screen reader hears its full words. */
@Composable
private fun EndFact(end: RowEnd) = FactsText(
    end.text,
    Modifier.semantics { contentDescription = end.spoken },
    style = GhemotocText.meta,
    color = GhemotocTokens.colors.meta,
)
