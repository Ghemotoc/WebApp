/*
 * Picks how a chapter's text is laid out: prose, a play, a poem, a recipe or a how-to (APPS-HUB-3;
 * the website's S1-E3-16 layouts).
 * Who calls it: ReaderPage, once per chapter, then once for each part on screen.
 * What it calls next: ChapterPartView, PlayPartView or PoemPartView.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.data.ChapterLayoutFields
import tech.ghemotoc.data.readLayoutFields
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__newerApp
import tech.ghemotoc.ui.story.interfaceLanguage

/**
 * A chapter's text, ready to draw one part at a time.
 *
 * @property parts the parts in order; their number is the number of items in the list.
 */
class ReaderText(private val chapter: ChapterAnswer, val parts: List<ChapterPart>) {
    /** What each part weighs, for the progress line. */
    val length = ChapterLength(parts)
    private val play = if (chapter.layout == "play") playParts(parts) else null
    private val poem = if (chapter.isPoem == true) {
        poemParts(parts, chapter.poemAlignment == CENTRED, chapter.showLineNumbers == true)
    } else {
        null
    }

    /** The part at [index], drawn. */
    @Composable
    fun Part(index: Int, look: TextLook) {
        when {
            play != null -> PlayPartView(play[index], chapter, look)
            poem != null -> PoemPartView(poem[index], chapter, look)
            else -> ChapterPartView(parts[index], chapter, look)
        }
    }
}

/** The text of [content], from its fields for a recipe or a how-to and from its body otherwise. */
@Composable
fun readerText(content: ReaderContent.Chapter): ReaderText {
    val chapter = content.answer
    val fields = remember(chapter) { chapter.readLayoutFields() }
    val writer = chapter.story.writer
    val writerName = coverWriterName(writer.handle, writer.displayName)
    val language = interfaceLanguage()
    val parts = when {
        fields is ChapterLayoutFields.Recipe && (fields.fields.ingredients.isNotEmpty() || fields.fields.steps.isNotEmpty()) ->
            recipeParts(fields.fields, writerName, language)
        fields is ChapterLayoutFields.HowTo && fields.fields.steps.isNotEmpty() ->
            howToParts(fields.fields, writerName, language)
        fields is ChapterLayoutFields.NeedsNewerApp ->
            listOf(ChapterPart.Paragraph(listOf(TextRun.Words(stringResource(Res.string.appReader__newerApp))))) + content.parts
        else -> content.parts
    }
    return remember(chapter, parts) { ReaderText(chapter, parts) }
}
