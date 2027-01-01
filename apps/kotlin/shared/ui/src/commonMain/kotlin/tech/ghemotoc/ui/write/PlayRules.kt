/*
 * What the keys and the buttons do in a play (S1-E16-43; the website's playMode.ts and
 * playCommands.ts, board D14).
 * Who calls it: TypingRules.kt for each key, ChapterEditorState for Scene, Name, Line and Direction.
 * What it calls next: EditorText.
 *
 * A name, a line and a stage direction are paragraphs of their own, a line right after its name.
 * A paragraph without words has no character to carry its kind, so the kind travels beside the text:
 * [emptyKind] says what stands there when nobody picked something else.
 */
package tech.ghemotoc.ui.write

import androidx.compose.ui.text.TextRange

/** The longest name a character may have (src/schemas/playCast.ts). */
internal const val LONGEST_CHARACTER_NAME = 40

private const val ENDS_A_NAME = ":"
private const val STARTS_A_DIRECTION = "("

/** What a paragraph without words is at [place]: a line right after a name, else the next name. */
internal fun emptyKind(text: EditorText, place: Int): ParagraphKind =
    if (nameBefore(text, place) != null) ParagraphKind.Line else ParagraphKind.Name

/** The kind of the paragraph at [place]. @param picked what was chosen for it while it has no words. */
internal fun playKindAt(text: EditorText, place: Int, picked: ParagraphKind?): ParagraphKind {
    val paragraph = paragraphAt(text.text, place)
    return if (paragraph.hasNoWords) picked ?: emptyKind(text, place) else text.looks[paragraph.first].kind
}

/** The name right above the paragraph that starts at [start], or null. */
private fun nameBefore(text: EditorText, start: Int): IntRange? {
    if (start < PARAGRAPH_GAP.length) return null
    return paragraphAt(text.text, start - PARAGRAPH_GAP.length)
        .takeIf { !it.hasNoWords && text.looks[it.first].kind == ParagraphKind.Name }
}

/**
 * A key that means something of its own in a play, or null when it only types.
 *
 * @param picked the kind chosen for the empty paragraph at the cursor.
 */
internal fun afterPlayKey(old: EditorText, change: TextChange, picked: ParagraphKind?): Typed? {
    val isEnter = change.words.isNotEmpty() && change.words.all { it == '\n' || it == '\r' }
    if (change.start != change.end) return afterPlayDeletion(old, change)
    val kind = playKindAt(old, change.start, picked)
    val paragraph = paragraphAt(old.text, change.start)
    val isAtEnd = change.start == paragraph.last
    return when {
        isEnter && paragraph.hasNoWords -> Typed(old, TextRange(change.start), kindAfterEmpty(kind))
        isEnter && kind == ParagraphKind.Name -> goToLine(old, paragraph)
        isEnter && (kind == ParagraphKind.Line || isAtEnd) -> withNextSpeech(old, change.start, paragraph)
        change.words == ENDS_A_NAME && isAtEnd && canBeName(old, paragraph, kind) ->
            goToLine(old.withKind(paragraph.first, paragraph.last, ParagraphKind.Name), paragraph)
        change.words == STARTS_A_DIRECTION && paragraph.hasNoWords && kind == ParagraphKind.Name ->
            typedInEmpty(old, change, ParagraphKind.Direction)
        paragraph.hasNoWords && '\n' !in change.words -> typedInEmpty(old, change, kind)
        else -> null
    }
}

/** Enter in a paragraph without words changes what it is. */
private fun kindAfterEmpty(kind: ParagraphKind): ParagraphKind =
    if (kind == ParagraphKind.Name) ParagraphKind.Direction else ParagraphKind.Name

/** The first words of a paragraph take its kind. */
private fun typedInEmpty(old: EditorText, change: TextChange, kind: ParagraphKind): Typed {
    val changed = old.replace(change.start, change.end, change.words, CharacterLook(kind = kind))
    return Typed(changed, TextRange(change.start + change.words.length))
}

/** Whether a colon after this paragraph makes it a name: it is one, or a few plain words. */
private fun canBeName(text: EditorText, paragraph: IntRange, kind: ParagraphKind): Boolean {
    val words = text.text.substring(paragraph.first, paragraph.last)
    val isShort = words.isNotBlank() && words.length <= LONGEST_CHARACTER_NAME && words.none { it == '\n' || it == FOOTNOTE_SIGN }
    return isShort && (kind == ParagraphKind.Name || kind == ParagraphKind.Body)
}

/** Backspace at the start of a line goes back to its name, so the two never run together. */
private fun afterPlayDeletion(old: EditorText, change: TextChange): Typed? {
    val isOneNewLine = change.words.isEmpty() && change.end - change.start == 1 && old.text[change.start] == '\n'
    if (!isOneNewLine) return null
    val next = newLineEnd(old.text, change.start)
    val name = nameBefore(old, next) ?: return null
    val isLine = old.looks.getOrNull(next)?.kind == ParagraphKind.Line && old.text[next] != '\n'
    return if (isLine) Typed(old, TextRange(name.last)) else null
}

/** The first place after the new lines at [place]. */
private fun newLineEnd(text: String, place: Int): Int {
    var end = place
    while (end < text.length && text[end] == '\n') end++
    return end
}

/** The cursor goes from the name at [name] to its line, and makes room for one that isn't there yet. */
internal fun goToLine(text: EditorText, name: IntRange): Typed {
    val next = name.last + PARAGRAPH_GAP.length
    val hasLine = next < text.text.length && text.text[next] != '\n' && text.looks[next].kind == ParagraphKind.Line
    if (hasLine) return Typed(text, TextRange(next))
    return Typed(text.replace(name.last, name.last, PARAGRAPH_GAP, PlainLook), TextRange(next))
}

/** Enter in a line: the next speech starts, and the words after the cursor become its line. */
private fun withNextSpeech(old: EditorText, place: Int, paragraph: IntRange): Typed {
    if (place == paragraph.last) {
        return Typed(old.replace(place, place, PARAGRAPH_GAP, PlainLook), TextRange(place + PARAGRAPH_GAP.length), ParagraphKind.Name)
    }
    val moved = old.withKind(place, paragraph.last, ParagraphKind.Line)
    val isAtStart = place == paragraph.first
    val gaps = if (isAtStart) PARAGRAPH_GAP else PARAGRAPH_GAP + PARAGRAPH_GAP
    val cursor = if (isAtStart) place else place + PARAGRAPH_GAP.length
    return Typed(moved.replace(place, place, gaps, PlainLook), TextRange(cursor), ParagraphKind.Name)
}

/** Scene, Name, Line or Direction on the format bar: the paragraph at [place] becomes [kind], its words kept. */
internal fun withPlayKind(old: EditorText, place: Int, picked: ParagraphKind?, kind: ParagraphKind): Typed {
    val now = playKindAt(old, place, picked)
    val paragraph = paragraphAt(old.text, place)
    return when {
        now == kind -> Typed(old, TextRange(place), picked)
        kind == ParagraphKind.Name -> toName(old, paragraph, now)
        kind == ParagraphKind.Line && now == ParagraphKind.Name && !paragraph.hasNoWords -> goToLine(old, paragraph)
        paragraph.hasNoWords -> Typed(old, TextRange(place), kind)
        else -> Typed(old.withKind(paragraph.first, paragraph.last, kind), TextRange(place))
    }
}

/** To the name of the line at [paragraph]; words without a name get an empty one above them. */
private fun toName(old: EditorText, paragraph: IntRange, now: ParagraphKind): Typed {
    val name = nameBefore(old, paragraph.first)
    if (now == ParagraphKind.Line && name != null) return Typed(old, TextRange(name.last))
    if (paragraph.hasNoWords) return Typed(old, TextRange(paragraph.first), ParagraphKind.Name)
    val lines = old.withKind(paragraph.first, paragraph.last, ParagraphKind.Line)
    val changed = lines.replace(paragraph.first, paragraph.first, PARAGRAPH_GAP, PlainLook)
    return Typed(changed, TextRange(paragraph.first), ParagraphKind.Name)
}

/**
 * Puts a character's [name] at the cursor and goes on to the line. In a line or a direction with
 * words the name starts the next speech, under them.
 */
internal fun withName(old: EditorText, place: Int, name: String): Typed {
    val paragraph = paragraphAt(old.text, place)
    if (!paragraph.hasNoWords && old.looks[paragraph.first].kind != ParagraphKind.Name) {
        val under = old.replace(paragraph.last, paragraph.last, PARAGRAPH_GAP, PlainLook)
        return withName(under, paragraph.last + PARAGRAPH_GAP.length, name)
    }
    val changed = old.replace(paragraph.first, paragraph.last, name, CharacterLook(kind = ParagraphKind.Name))
    return goToLine(changed, paragraph.first..(paragraph.first + name.length))
}

/** Gives a character a new name everywhere in the text. @return the text and how many names changed. */
internal fun withCharacterRenamed(old: EditorText, oldName: String, newName: String): Pair<EditorText, Int> {
    val wanted = oldName.trim().lowercase()
    val names = paragraphRanges(old.text).filter { range ->
        old.looks[range.first].kind == ParagraphKind.Name && old.text.substring(range).trim().lowercase() == wanted
    }
    val look = CharacterLook(kind = ParagraphKind.Name)
    // From the last to the first, so the places of the others stay right.
    val text = names.asReversed().fold(old) { text, range -> text.replace(range.first, range.last + 1, newName, look) }
    return text to names.size
}

/** The most names over the keyboard: of the cast, and of the ones that fit what is typed. */
private const val MOST_NAMES = 8
private const val MOST_FITTING_NAMES = 6

/**
 * The names to offer over the keyboard: the start of the [cast], or, while a name is [typed], the
 * ones that begin with it and then the ones with a later word that does.
 */
fun namesToOffer(cast: List<String>, typed: String?): List<String> {
    val wanted = typed.orEmpty().trim().lowercase()
    if (wanted.isEmpty()) return cast.take(MOST_NAMES)
    val (first, others) = cast.partition { it.lowercase().startsWith(wanted) }
    val later = others.filter { name -> name.lowercase().split(' ').any { it.startsWith(wanted) } }
    return (first + later).take(MOST_FITTING_NAMES)
}

/** The typed name when it could join the [cast]: it isn't there yet and isn't too long. */
fun newNameIn(cast: List<String>, typed: String?): String? =
    typed?.trim()?.takeIf { name ->
        name.isNotEmpty() && name.length <= LONGEST_CHARACTER_NAME && cast.none { it.equals(name, ignoreCase = true) }
    }
