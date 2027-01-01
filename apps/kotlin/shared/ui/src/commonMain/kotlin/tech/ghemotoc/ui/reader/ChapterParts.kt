/*
 * What a chapter is made of once its Markdown is read (APPS-HUB-3; the website's document in
 * src/features/writing/lib/chapterMarkdown.ts).
 * Who calls it: ChapterMarkdown.kt builds these; PlayScript.kt, PoemLines.kt and ChapterText.kt
 * read them.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.reader

/** A piece of a line: words with one look, a line break or a footnote's mark. */
sealed interface TextRun {
    /**
     * Words that look the same.
     *
     * @property link the address they open, or null.
     * @property isCrossedOut true for a line a writing guide warns about; a word before it says so too.
     */
    data class Words(
        val text: String,
        val isBold: Boolean = false,
        val isItalic: Boolean = false,
        val link: String? = null,
        val isCrossedOut: Boolean = false,
    ) : TextRun

    /** The writer's own new line inside a paragraph. */
    data object LineBreak : TextRun

    /** A footnote: its number in the chapter and what it says. */
    data class Footnote(val number: Int, val note: String) : TextRun
}

/** One block of a chapter, drawn under the one before it. */
sealed interface ChapterPart {
    /** Ordinary text. */
    data class Paragraph(val runs: List<TextRun>) : ChapterPart

    /** A heading inside the chapter; [level] is 2 or 3, because 1 is the story's own title. */
    data class Heading(val level: Int, val runs: List<TextRun>) : ChapterPart

    /** A quotation, holding parts of its own. */
    data class Quote(val parts: List<ChapterPart>) : ChapterPart

    /** A list; [firstNumber] is null for bullets. */
    data class ItemList(val firstNumber: Int?, val items: List<List<ChapterPart>>) : ChapterPart

    /** The gap between two scenes ("* * *"). */
    data object SceneBreak : ChapterPart

    /** A picture of the chapter, by its id in the chapter's answer. */
    data class Picture(val pictureId: String, val description: String) : ChapterPart

    /** A music or video card, by its id in the chapter's answer. */
    data class Card(val cardId: String, val title: String) : ChapterPart
}

/** The words alone, without their look; footnotes are left out. */
val List<TextRun>.plainText: String
    get() = joinToString("") { run ->
        when (run) {
            is TextRun.Words -> run.text
            TextRun.LineBreak -> "\n"
            is TextRun.Footnote -> ""
        }
    }
