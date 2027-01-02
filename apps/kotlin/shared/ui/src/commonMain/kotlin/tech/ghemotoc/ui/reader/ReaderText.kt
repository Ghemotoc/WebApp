/*
 * Picks how a chapter's text is laid out: prose, a play, a poem, a film script, a recipe or a how-to
 * (APPS-HUB-3, S1-E16-90; the website's S1-E3-16 layouts).
 * Who calls it: ReaderPage, once per chapter, then once for each part on screen.
 * What it calls next: ChapterPartView, PlayPartView, PoemPartView, ScriptPartView or LayoutRowView.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.unit.Dp
import kotlin.time.Clock
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.rules.isRightToLeft
import tech.ghemotoc.data.ChapterLayoutFields
import tech.ghemotoc.data.readLayoutFields
import tech.ghemotoc.ui.components.RunningWith
import tech.ghemotoc.ui.platform.rememberDeviceNotes
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__newerApp
import tech.ghemotoc.ui.theme.GhemotocSpace

/**
 * A chapter's text, ready to draw one part at a time.
 *
 * @property parts the parts in order; their number is the number of items in the list.
 * @property cook the ticks, servings and timers of a recipe or a guide; null for any other chapter.
 */
class ReaderText(private val chapter: ChapterAnswer, val parts: List<ChapterPart>, val cook: CookState? = null) {
    /** What each part weighs, for the progress line. */
    val length = ChapterLength(parts)
    private val play = if (chapter.layout == "play") playParts(parts) else null
    private val script = if (chapter.layout == "script") scriptParts(parts) else null
    private val poem = if (chapter.isPoem == true) {
        poemParts(parts, chapter.poemAlignment == CENTRED, chapter.showLineNumbers == true)
    } else {
        null
    }

    /** The recipe's steps, one page each in Cook view. */
    val steps: List<LayoutRow.RecipeStep> = parts.filterIsInstance<LayoutRow.RecipeStep>()

    /** The chapter's pictures by their id, for the photos of the steps. */
    val pictures get() = chapter.pictures

    /** The space under the part at [index]. */
    @Composable
    fun gapUnder(index: Int): Dp {
        if (script != null) return scriptGap(script[index], script.getOrNull(index + 1)).size
        val isSongPart = (poem?.getOrNull(index + 1) as? PoemPart.Stanza)?.name != null
        return when {
            isSongPart -> GhemotocSpace.songParts
            hasGapUnder(index) -> GhemotocSpace.paragraphs
            else -> GhemotocSpace.none
        }
    }

    /**
     * Whether a paragraph's space goes under the part at [index]. The rows of a recipe and a guide
     * keep the space over them, so only the photo of the dish needs one, between the name and itself.
     */
    private fun hasGapUnder(index: Int): Boolean {
        val next = parts.getOrNull(index + 1)
        return next is ChapterPart.Picture || (parts[index] !is LayoutRow && next !is LayoutRow)
    }

    /** Where the step at [place] stands among the parts. */
    fun indexOfStep(place: Int): Int = parts.indexOfFirst { it is LayoutRow.RecipeStep && it.place == place }

    /**
     * The words of the part at [index] a note can be on, or null: a paragraph of prose, a stanza or
     * a speech, never a heading, a list, or a line of a recipe or a guide, as on the website.
     */
    fun notableRuns(index: Int): List<TextRun>? = (parts[index] as? ChapterPart.Paragraph)?.runs?.takeIf { cook == null }

    /** Whether the chapter is read in lines, so that a note is on lines and not on sentences. */
    val isPoem: Boolean get() = poem != null

    /** The words of the part at [index] that can be selected, or null. Only a poem keeps its line breaks. */
    fun plainWords(index: Int): String? =
        notableRuns(index)?.plainText?.let { if (isPoem) it else it.replace('\n', ' ') }?.takeIf { it.isNotBlank() }

    /** The part at [index], drawn; bullets and indents stand on the side where the story's language starts. */
    @Composable
    fun Part(index: Int, look: TextLook, marks: TextMarks = NoMarks) =
        RunningWith(isRightToLeft(chapter.story.languageCode)) { DrawnPart(index, look, marks) }

    @Composable
    private fun DrawnPart(index: Int, look: TextLook, marks: TextMarks) {
        val part = parts[index]
        when {
            part is LayoutRow && cook != null -> LayoutRowView(part, chapter, cook, look)
            play != null -> PlayPartView(play[index], chapter, look, marks)
            script != null -> ScriptPartView(script[index], chapter, look, marks)
            poem != null -> PoemPartView(poem[index], chapter, look, marks)
            else -> ChapterPartView(parts[index], chapter, look, marks)
        }
    }
}

/** The text of [content], from its fields for a recipe or a how-to and from its body otherwise. */
@Composable
fun readerText(content: ReaderContent.Chapter): ReaderText {
    val chapter = content.answer
    val fields = remember(chapter) { chapter.readLayoutFields() }
    val rows = remember(fields) { rowsOf(fields) }
    val notes = rememberDeviceNotes()
    val cook = remember(chapter.id, rows != null) {
        if (rows == null) null else CookState(chapter.id, servesOf(fields), notes) { Clock.System.now().toEpochMilliseconds() }
    }
    val parts = when {
        rows != null -> rows
        fields is ChapterLayoutFields.NeedsNewerApp ->
            listOf(ChapterPart.Paragraph(listOf(TextRun.Words(stringResource(Res.string.appReader__newerApp))))) + content.parts
        else -> content.parts
    }
    return remember(chapter, parts, cook) { ReaderText(chapter, parts, cook) }
}

/** The rows of a recipe or a guide, or null when its body is all there is, as on the website. */
private fun rowsOf(fields: ChapterLayoutFields?): List<ChapterPart>? = when (fields) {
    is ChapterLayoutFields.Recipe ->
        fields.fields.takeIf { it.ingredients.isNotEmpty() || it.steps.isNotEmpty() }?.let(::recipeRows)
    is ChapterLayoutFields.HowTo ->
        fields.fields.takeIf { it.materials.isNotEmpty() || it.steps.isNotEmpty() }?.let(::guideRows)
    else -> null
}

/** How many a recipe is written for; 0 for a guide, which has no servings. */
private fun servesOf(fields: ChapterLayoutFields?): Double = (fields as? ChapterLayoutFields.Recipe)?.fields?.writtenServes ?: 0.0
