/*
 * The plan of a downloaded classic: which pages the file has, in order, and what stands on each
 * (S1-E16-32; Kotlin port of the website's src/lib/book-file/bookFileTypes.ts).
 * Who makes it: planBookFile() and chapterBlocks().
 * Who reads it: BookEpub.kt, and later the PDF maker, so both files always say the same.
 */
package tech.ghemotoc.ui.bookfile

import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.core.rules.ScriptKind

/**
 * A piece of a line in one look. A line break inside a paragraph is a "\n" in the text.
 *
 * @property link the full address, when the words are a link.
 * @property noteNumber set for a footnote's raised number; its words stand in [BookBlock.Notes].
 */
data class BookRun(
    val text: String,
    val isBold: Boolean = false,
    val isItalic: Boolean = false,
    val link: String? = null,
    val noteNumber: Int? = null,
)

/** One line of a poem and how far it is moved in, 0 to 4 steps. */
data class BookPoemLine(val indentSteps: Int, val runs: List<BookRun>)

/** One piece of a chapter's text. */
sealed interface BookBlock {
    /** Ordinary text. */
    data class Paragraph(val runs: List<BookRun>) : BookBlock

    /** A heading inside the chapter; [level] is 2 or 3, because 1 is the chapter's own. */
    data class Heading(val level: Int, val isCentred: Boolean, val runs: List<BookRun>) : BookBlock

    /** The gap between two scenes. */
    data object SceneBreak : BookBlock

    /** A quotation, holding pieces of its own. */
    data class Quote(val blocks: List<BookBlock>) : BookBlock

    /** A list; [firstNumber] is null for bullets. */
    data class ItemList(val firstNumber: Int?, val items: List<List<BookBlock>>) : BookBlock

    /**
     * A poem's lines up to the next empty one.
     *
     * @property name of a song's part, such as "Chorus"; null in a poem.
     */
    data class Stanza(val isCentred: Boolean, val lines: List<BookPoemLine>, val name: String? = null) : BookBlock

    /** What someone says in a play. */
    data class Speech(val name: String, val runs: List<BookRun>) : BookBlock

    /** What is heard in an audio drama; [word] is the writer's own, "Sound" or "Music". */
    data class Sound(val word: String, val runs: List<BookRun>) : BookBlock

    /** One line of a film script. */
    data class ScriptLine(val kind: ScriptKind, val runs: List<BookRun>) : BookBlock

    /** What happens on stage; the one that sets a scene stands in the middle. */
    data class Direction(val isCentred: Boolean, val runs: List<BookRun>) : BookBlock

    /** The chapter's footnotes, in the order of their numbers. */
    data class Notes(val notes: List<String>) : BookBlock

    /**
     * A picture the writer put in the text; only files of a writer's own work have it.
     *
     * @property description for people who can't see it.
     * @property missingLine what stands there when the picture can't be read.
     */
    data class Picture(val pictureId: String, val description: String, val missingLine: String = description) : BookBlock

    /** A short line on its own, such as "Role: Lead"; the lines after it start at the edge too. */
    data class Line(val runs: List<BookRun>) : BookBlock

    /** A character's name beside their picture, or beside their [initials] without one. */
    data class Face(val name: String, val pictureId: String?, val initials: String) : BookBlock
}

/** Scenes, names and transitions are written as the writer typed them and printed in capitals. */
internal val ScriptKind.isInCapitals: Boolean
    get() = this == ScriptKind.SCENE || this == ScriptKind.CHARACTER || this == ScriptKind.TRANSITION

/** A chapter's heading: its place ("Chapter 3") above its own title, when it has one. */
data class BookHeading(val place: String, val title: String?) {
    /** "Chapter 3: The storm". */
    val onOneLine: String get() = if (title == null) place else "$place: $title"
}

/**
 * One line of the contents.
 *
 * @property number drawn before the title; null for a prologue or another named part.
 */
data class BookContentsEntry(val number: Int?, val title: String) {
    /** "3. The storm", or a prologue's name. */
    val onOneLine: String get() = if (number == null) title else "$number. $title"
}

/** A play's characters and the word above them. */
data class BookCast(val heading: String, val members: List<CastMember>)

/** One page of the file, or one run of pages for a chapter. */
sealed interface BookPage {
    /** The cover; [description] is what a screen reader says. */
    data class Cover(val description: String) : BookPage

    /**
     * The title page.
     *
     * @property chapter only in a file with one chapter.
     * @property translatorLine "Translated by …", or null.
     * @property madeBy the product's name, at the foot of the page.
     */
    data class Title(
        val title: String,
        val author: String,
        val chapter: BookHeading?,
        val translatorLine: String?,
        val madeBy: String,
    ) : BookPage

    /** Where the text comes from and who may use it (LEGAL's words). */
    data class Publisher(val paragraphs: List<List<BookRun>>) : BookPage

    /** The contents, one entry for each chapter, in order. */
    data class Contents(val heading: String, val entries: List<BookContentsEntry>) : BookPage

    /** A chapter; [cast] stands before the first one that is a play. */
    data class Chapter(val heading: BookHeading, val cast: BookCast?, val blocks: List<BookBlock>) : BookPage

    /** The last page, with the way back to the book. */
    data class Last(val line: String, val linkText: String, val linkUrl: String) : BookPage
}

/**
 * The whole file.
 *
 * @property languageCode the book's own language.
 * @property wordsLanguageCode the language of the words around the book: the publisher's page, the
 *   contents and the last page.
 * @property identifier the file's own name for e-readers: the book's public address, or the
 *   chapter's. It is the same for every reader, so it says nothing about who downloaded it.
 * @property textChangedAt when the text last changed on the site. EPUB asks for a date, and the day
 *   of the download must not be in the file (Vera, PRIVACY, 27 Dec 2026).
 */
data class BookFilePlan(
    val title: String,
    val author: String,
    val languageCode: String,
    val wordsLanguageCode: String,
    val identifier: String,
    val textChangedAt: String,
    val pages: List<BookPage>,
)
