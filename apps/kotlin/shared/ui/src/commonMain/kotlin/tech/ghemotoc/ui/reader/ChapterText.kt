/*
 * Draws the parts of a chapter in prose (APPS-HUB-3; board B02).
 * Who calls it: ReaderPage, one list item for each part; PlayText and PoemText for the parts that
 * aren't speeches or stanzas; GuidePage for a writing guide.
 * What it calls next: RunsText for words, ChapterPicture for pictures, ChapterMedia for cards.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.pictures.ChapterPicture
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace

private const val BIG_HEADING = 1.2f
private const val SMALL_HEADING = 1.05f

/** Any part of a chapter, with its ordinary look. @param chapter holds its pictures and cards; null for a guide, which has none. */
@Composable
fun ChapterPartView(part: ChapterPart, chapter: ChapterAnswer?, look: TextLook, marks: TextMarks = NoMarks) {
    when (part) {
        is ChapterPart.Paragraph -> RunsText(part.runs, look, marks.modifier.fillMaxWidth(), marks = marks)
        is ChapterPart.Heading -> HeadingInText(part, look)
        is ChapterPart.Quote -> PartColumn(part.parts, chapter, look, Modifier.padding(start = GhemotocSpace.quoteIndent))
        is ChapterPart.ItemList -> ItemListView(part, chapter, look)
        ChapterPart.SceneBreak -> SceneBreakView(look)
        is ChapterPart.Picture -> ChapterPicture(
            chapter?.pictures?.get(part.pictureId),
            part.description,
            onReport = look.onReportPicture?.let { report -> { report(part) } },
        )
        is ChapterPart.Card -> CardView(part, chapter?.embeds?.get(part.cardId))
        // ReaderText draws these itself, because they need the ticks and the timers.
        is LayoutRow -> Unit
    }
}

/** Parts under each other, for quotes and list items. */
@Composable
private fun PartColumn(parts: List<ChapterPart>, chapter: ChapterAnswer?, look: TextLook, modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.paragraphs / 2)) {
        parts.forEach { ChapterPartView(it, chapter, look) }
    }
}

/** A heading the writer put inside the chapter; screen readers can jump to it. */
@Composable
private fun HeadingInText(part: ChapterPart.Heading, look: TextLook) {
    val size = if (part.level == 2) BIG_HEADING else SMALL_HEADING
    RunsText(
        part.runs,
        look,
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.small).semantics { heading() },
        style = look.scaled(size, FontWeight.SemiBold),
    )
}

/** Each item beside its bullet or number. */
@Composable
private fun ItemListView(list: ChapterPart.ItemList, chapter: ChapterAnswer?, look: TextLook) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        list.items.forEachIndexed { index, item ->
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                val mark = if (list.firstNumber == null) "•" else "${list.firstNumber + index}."
                Text(mark, Modifier.widthIn(min = GhemotocSize.listMark), style = look.body, textAlign = TextAlign.End)
                PartColumn(item, chapter, look, Modifier.weight(1f))
            }
        }
    }
}

/** Three stars between two scenes; a screen reader goes straight on to the next words. */
@Composable
private fun SceneBreakView(look: TextLook) {
    Text(
        "* * *",
        Modifier.fillMaxWidth().padding(vertical = GhemotocSpace.small).clearAndSetSemantics { },
        style = look.body,
        textAlign = TextAlign.Center,
    )
}
