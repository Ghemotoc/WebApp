/*
 * The words of a post (S1-E16-24; the website's ForumMarkdown): paragraphs, line breaks, bold,
 * italic, links, quotes and lists. Everything else keeps its words and loses its look (CLAUDE.md
 * rule 8).
 * Who calls it: ThreadPosts; plainWords() for one line of a post.
 * What it calls next: the reader's own Markdown, so a mark means the same in a chapter and a post.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.core.rules.startsRightToLeft
import tech.ghemotoc.ui.components.RunningWith
import tech.ghemotoc.ui.components.byItsLetters
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.RunsText
import tech.ghemotoc.ui.reader.TextLook
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A post's words, in the interface's font. A quoted poem keeps its lines (S1-E5-20). */
@Composable
internal fun PostText(markdown: String, modifier: Modifier = Modifier) {
    val parts = remember(markdown) { chapterParts(markdown) }
    PostParts(parts, postLook(), modifier)
}

/** Parts under each other, for a post, a quote and a list item. */
@Composable
private fun PostParts(parts: List<ChapterPart>, look: TextLook, modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        parts.forEach { part ->
            when (part) {
                is ChapterPart.Paragraph -> PostLine(part.runs, look)
                // The website has no headings in posts either: the words stay, as a paragraph.
                is ChapterPart.Heading -> PostLine(part.runs, look)
                // The indent and the bullets stand where the words start.
                is ChapterPart.Quote -> RunningWith(startsRightToLeft(wordsOf(part))) {
                    PostParts(part.parts, look, Modifier.padding(start = GhemotocSpace.quoteIndent))
                }
                is ChapterPart.ItemList -> RunningWith(startsRightToLeft(wordsOf(part))) { PostList(part, look) }
                // Pictures, cards and a recipe's rows don't exist in posts.
                else -> Unit
            }
        }
    }
}

/** One paragraph; the writer's own line breaks stay. */
@Composable
private fun PostLine(runs: List<TextRun>, look: TextLook) = RunsText(runs, look, Modifier.fillMaxWidth(), joinsLines = false)

/** Each item beside its bullet or number. */
@Composable
private fun PostList(list: ChapterPart.ItemList, look: TextLook) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        list.items.forEachIndexed { index, item ->
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
                val mark = list.firstNumber?.let { "${it + index}." } ?: "•"
                Text(mark, Modifier.widthIn(min = GhemotocSize.listMark), style = look.body, textAlign = TextAlign.End)
                PostParts(item, look, Modifier.weight(1f))
            }
        }
    }
}

/** The interface's body text; each paragraph starts at the side its first letter asks for. Posts have no footnotes and no pictures. */
@Composable
private fun postLook(): TextLook {
    val body = GhemotocText.body.byItsLetters().copy(color = GhemotocTokens.colors.body)
    return TextLook(body, plain = body, column = GhemotocSize.widestMessage, onFootnote = {}, onReportPicture = null)
}

/** A post in one line without its marks, for "Quoting mara: …" and a quote's box. */
fun plainWords(markdown: String): String =
    chapterParts(markdown).joinToString(" ") { wordsOf(it) }.replace(Regex("\\s+"), " ").trim()

/** The words of one part. */
private fun wordsOf(part: ChapterPart): String = when (part) {
    is ChapterPart.Paragraph -> wordsOf(part.runs)
    is ChapterPart.Heading -> wordsOf(part.runs)
    is ChapterPart.Quote -> part.parts.joinToString(" ") { wordsOf(it) }
    is ChapterPart.ItemList -> part.items.flatten().joinToString(" ") { wordsOf(it) }
    else -> ""
}

private fun wordsOf(runs: List<TextRun>): String = runs.filterIsInstance<TextRun.Words>().joinToString("") { it.text }
