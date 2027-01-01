/*
 * The text in one field of the chapter editor, and the look of each of its characters (S1-E16-13).
 * Who calls it: ChapterEditorState changes it as the writer types; WrittenMarkdown.kt stores it;
 * EditorLook.kt draws it.
 * What it calls next: nothing.
 *
 * Paragraphs are separated by an empty line, and one new line alone is a line break inside a
 * paragraph (a line of a poem). A look belongs to a character, so moving, joining and splitting
 * paragraphs needs no rules of its own: the characters bring their look along.
 */
package tech.ghemotoc.ui.write

/** What separates two paragraphs. */
internal const val PARAGRAPH_GAP = "\n\n"

/** A scene break, alone in its paragraph. */
internal const val SCENE_BREAK = "* * *"

/** Stands in the text for one footnote; its note is in the character's look. */
internal const val FOOTNOTE_SIGN = '\uFFFC'

/** What kind of paragraph a character belongs to; its first character decides. */
enum class ParagraphKind {
    Body,
    Heading,
    SmallHeading,
    Quote,

    /** In a play: who speaks. The [Line] right after it is theirs. */
    Name,

    /** In a play: what someone says. */
    Line,

    /** In a play: what happens on stage. It is always in italics, so its characters aren't marked so. */
    Direction,
}

/** An act or a scene in a play, a heading anywhere else. */
internal val ParagraphKind.isHeading: Boolean get() = this == ParagraphKind.Heading || this == ParagraphKind.SmallHeading

/**
 * How one character looks.
 *
 * @property link the address it opens, or null.
 * @property note a footnote's words, on a [FOOTNOTE_SIGN] only.
 */
data class CharacterLook(
    val isBold: Boolean = false,
    val isItalic: Boolean = false,
    val link: String? = null,
    val note: String? = null,
    val kind: ParagraphKind = ParagraphKind.Body,
)

/** The two looks the toolbar sets. */
enum class Emphasis { Bold, Italic }

/** Words without any look. */
internal val PlainLook = CharacterLook()

/** Text with a look for each character; [looks] is as long as [text]. */
data class EditorText(val text: String = "", val looks: List<CharacterLook> = emptyList()) {
    init {
        require(text.length == looks.size) { "Every character needs a look." }
    }

    /** Whether the characters from [start] to [end] all have [emphasis]; new lines don't count. */
    fun has(emphasis: Emphasis, start: Int, end: Int): Boolean {
        val letters = (start until end).filter { text[it] != '\n' }
        return letters.isNotEmpty() && letters.all { looks[it].has(emphasis) }
    }

    /** Gives the characters from [start] to [end] [emphasis], or takes it away. */
    fun with(emphasis: Emphasis, start: Int, end: Int, isOn: Boolean): EditorText =
        copy(looks = looks.mapIndexed { index, look -> if (index in start until end) look.with(emphasis, isOn) else look })

    /**
     * Puts [words] in place of the characters from [start] to [end].
     *
     * @param look the look for the new words, or null to go on as the characters before them.
     */
    fun replace(start: Int, end: Int, words: String, look: CharacterLook? = null): EditorText {
        val ownLook = look ?: lookForTypingAt(start, end)
        // Words after a new line start an ordinary paragraph, not another heading or quote.
        val firstLine = words.substringBefore('\n').length
        val newLooks = words.indices.map { if (it <= firstLine) ownLook else ownLook.copy(kind = ParagraphKind.Body) }
        return EditorText(
            text.substring(0, start) + words + text.substring(end),
            looks.subList(0, start) + newLooks + looks.subList(end, looks.size),
        )
    }

    /** The look of words typed over the characters from [start] to [end]. */
    fun lookForTypingAt(start: Int, end: Int = start): CharacterLook {
        val startsParagraph = start == 0 || text[start - 1] == '\n'
        // Typing over a selection keeps its look; at the start of a line there is nothing to go on from.
        if (end > start) return looks[start].copy(note = null)
        val after = looks.getOrNull(start)?.takeIf { text[start] != '\n' }
        if (startsParagraph) return CharacterLook(kind = after?.kind ?: ParagraphKind.Body)
        val before = looks[start - 1]
        // A link goes on only inside itself, never past its last word.
        return before.copy(note = null, link = before.link.takeIf { it == after?.link })
    }
}

/** Whether this look has [emphasis]. */
internal fun CharacterLook.has(emphasis: Emphasis): Boolean = when (emphasis) {
    Emphasis.Bold -> isBold
    Emphasis.Italic -> isItalic
}

/** This look with [emphasis] on or off. */
internal fun CharacterLook.with(emphasis: Emphasis, isOn: Boolean): CharacterLook = when (emphasis) {
    Emphasis.Bold -> copy(isBold = isOn)
    Emphasis.Italic -> copy(isItalic = isOn)
}

/** A change to make in a text: the characters from [start] to [end] become [words]. */
internal data class TextEdit(val start: Int, val end: Int, val words: String)

/** Makes [edits], which don't overlap; [place] moves along with the character after it. */
internal fun EditorText.edited(edits: List<TextEdit>, place: Int): Pair<EditorText, Int> {
    var text = this
    var moved = place
    // From the last to the first, so the places of the ones still to come stay right.
    for (edit in edits.sortedByDescending { it.start }) {
        text = text.replace(edit.start, edit.end, edit.words, PlainLook)
        moved = when {
            moved >= edit.end -> moved + edit.words.length - (edit.end - edit.start)
            moved > edit.start -> edit.start
            else -> moved
        }
    }
    return text to moved
}

/** The paragraph at [place]: its first character and the place after its last one. */
internal fun paragraphAt(text: String, place: Int): IntRange {
    val gapBefore = if (place < PARAGRAPH_GAP.length) -1 else text.lastIndexOf(PARAGRAPH_GAP, place - PARAGRAPH_GAP.length)
    val gapAfter = text.indexOf(PARAGRAPH_GAP, place)
    val start = if (gapBefore < 0) 0 else gapBefore + PARAGRAPH_GAP.length
    return start..(if (gapAfter < 0) text.length else gapAfter)
}

/** The line at [place]: its first character and the place after its last one. */
internal fun lineAt(text: String, place: Int): IntRange {
    val start = if (place == 0) 0 else text.lastIndexOf('\n', place - 1) + 1
    val end = text.indexOf('\n', place)
    return start..(if (end < 0) text.length else end)
}

/** Whether the paragraph or line has no words. */
internal val IntRange.hasNoWords: Boolean get() = first == last

/** Makes the characters from [start] to [end] a paragraph of [kind]. */
internal fun EditorText.withKind(start: Int, end: Int, kind: ParagraphKind): EditorText =
    copy(looks = looks.mapIndexed { index, look -> if (index in start until end) look.copy(kind = kind) else look })
