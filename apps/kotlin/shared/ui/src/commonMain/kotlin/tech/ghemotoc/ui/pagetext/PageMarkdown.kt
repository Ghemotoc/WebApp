/*
 * Draws a text staff wrote: paragraphs, headings, lists and links in the app's own type (S1-E16-22).
 * Who calls it: a help page, an answered question and a legal page.
 * What it calls next: chapterParts(), the one Markdown reader of the apps, and RunsText for the words.
 */
package tech.ghemotoc.ui.pagetext

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.LayoutRow
import tech.ghemotoc.ui.reader.RunsText
import tech.ghemotoc.ui.reader.TextLook
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.reader.plainText
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The text.
 *
 * @param markdown with its brand names already filled in (brandedMarkdown).
 * @param language the language it is written in, so its letters are drawn and read right.
 */
@Composable
internal fun PageMarkdown(markdown: String, language: String, modifier: Modifier = Modifier) {
    val parts = remember(markdown) { chapterParts(markdown) }
    val body = GhemotocText.body.copy(color = GhemotocTokens.colors.body).inLanguage(language)
    val look = TextLook(body, plain = body, column = GhemotocSize.columnMax, onFootnote = {}, onReportPicture = null)
    PartsColumn(parts, look, modifier)
}

/** Parts under each other, also inside a list or a quotation. */
@Composable
private fun PartsColumn(parts: List<ChapterPart>, look: TextLook, modifier: Modifier = Modifier) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        parts.forEach { PartView(it, look) }
    }
}

/** One part. Pictures and cards belong to chapters; a help text that holds one shows its words. */
@Composable
private fun PartView(part: ChapterPart, look: TextLook) {
    when (part) {
        is ChapterPart.Paragraph -> RunsText(part.runs, look, Modifier.fillMaxWidth())
        is ChapterPart.Heading -> SectionTitle(part.runs.plainText)
        is ChapterPart.Quote -> PartsColumn(part.parts, look, Modifier.padding(start = GhemotocSpace.quoteIndent))
        is ChapterPart.ItemList -> ItemsColumn(part, look)
        is ChapterPart.Picture -> if (part.description.isNotBlank()) PageText(part.description)
        is ChapterPart.Card -> PageText(part.title)
        ChapterPart.SceneBreak -> HorizontalDivider(color = GhemotocTokens.colors.border)
        // The rows of a recipe or a guide come from a chapter's own fields, never from a text.
        is LayoutRow -> PageText(part.words)
    }
}

/** Each item beside its bullet or number. */
@Composable
private fun ItemsColumn(list: ChapterPart.ItemList, look: TextLook) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        list.items.forEachIndexed { place, item ->
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                val mark = if (list.firstNumber == null) "•" else "${list.firstNumber + place}."
                Text(mark, Modifier.widthIn(min = GhemotocSize.listMark), style = look.body, textAlign = TextAlign.End)
                PartsColumn(item, look, Modifier.weight(1f))
            }
        }
    }
}
