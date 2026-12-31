/*
 * The chapter on the editor's page while the writer types (S1-E16-13, S1-E16-43).
 * Who calls it: ChapterEditorViewModel makes one for each text it opens; the page, the format bar
 * and the windows over them draw it and change it.
 * What it calls next: TypingRules.kt and the rules of lists, plays, poems, footnotes and links for
 * each change, ChapterParagraphs.kt to read and store the text, and [onChange], which hands the
 * words to ChapterSaver.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue
import tech.ghemotoc.data.ChapterWords

/** The most pictures one chapter takes (chapter_max_pictures). */
internal const val MOST_PICTURES = 30

/** One part of the page. */
sealed interface EditorPart {
    /** Something the app only shows, such as a numbered list or a video. */
    class Kept(val markdown: String) : EditorPart

    /** A picture between two texts. @property id its ID in the account. @property alt its words. */
    @Stable
    class Picture internal constructor(id: String, alt: String) : EditorPart {
        var id: String by mutableStateOf(id)
            internal set
        var alt: String by mutableStateOf(alt)
            internal set
    }

    /** A text field. @property value what the field holds; @property text the same with its looks. */
    @Stable
    class Field internal constructor(first: EditorText) : EditorPart {
        var text: EditorText by mutableStateOf(first)
            internal set
        var value: TextFieldValue by mutableStateOf(TextFieldValue(first.text))
            internal set

        /** What Bold or Italic was set to with nothing selected: it counts for the next words. */
        internal var nextWords: Map<Emphasis, Boolean> by mutableStateOf(emptyMap())

        /** In a play: what the paragraph at the cursor is while it has no words; null for the usual. */
        internal var emptyKind: ParagraphKind? by mutableStateOf(null)
    }
}

/** One footnote of the chapter. @property place where it stands in [field]. */
class NoteSpot internal constructor(val field: EditorPart.Field, internal val place: Int, val number: Int, val words: String)

/**
 * What a page that is only a part of a chapter starts from (S1-E16-40: one paragraph of a translation).
 *
 * @property notesBefore how many footnotes come before it in the chapter.
 * @property kind what the first words will be while there are none, such as a heading; null for the usual.
 */
class FieldStart(val notesBefore: Int = 0, val kind: ParagraphKind? = null)

/** The place in the text while a window is over it. */
private class Held(val field: EditorPart.Field, val value: TextFieldValue)

/**
 * The page.
 *
 * @param words the chapter as it is stored.
 * @param layout what Enter and the format bar do.
 * @param start for a part of a chapter.
 * @param onChange told the new words after each change; never for only opening the chapter.
 */
@Stable
class ChapterEditorState(
    words: ChapterWords,
    val layout: WritingLayout,
    private val start: FieldStart = FieldStart(),
    private val onChange: (ChapterWords) -> Unit,
) {
    /** The title as typed. */
    var title: String by mutableStateOf(words.title)
        private set

    /** The text fields, with the pictures and what the app only shows between them. */
    var parts: List<EditorPart> by mutableStateOf(chapterSections(words.body, layout).map { it.asPart() })
        private set

    /** The field the toolbar works on: the one touched last. */
    var active: EditorPart.Field by mutableStateOf(parts.filterIsInstance<EditorPart.Field>().last())
        private set

    /** The whole text as it is stored. Until the first change it is exactly what came in. */
    var body: String by mutableStateOf(words.body)
        private set

    /** Goes up each time the cursor belongs back in [active], after a window or a button. */
    internal var returns: Int by mutableIntStateOf(0)
        private set

    private var held: Held? = null

    /** Whether the writer was typing when the window opened. */
    private var belongsInText = false

    init {
        if (layout == WritingLayout.Play && active.text.text.isEmpty()) active.emptyKind = start.kind
    }

    /** How many pictures the chapter has. */
    val pictureCount: Int get() = parts.count { it is EditorPart.Picture }

    /** The writer changed the title. A title is one line. */
    fun typeTitle(typed: String) {
        val oneLine = typed.replace('\n', ' ')
        if (oneLine == title) return
        title = oneLine
        onChange(ChapterWords(title, body))
    }

    /** The cursor went into [field]. */
    fun focus(field: EditorPart.Field) {
        active = field
    }

    /** A window or the photos open over the page: remembers the selected words, which the phone lets go of. */
    fun holdPlace(isWriting: Boolean) {
        held = Held(active, active.value)
        belongsInText = isWriting
    }

    /** Selects the words again that were selected when the window opened. */
    fun takePlaceBack() {
        val place = held ?: return
        held = null
        if (place.field.text.text != place.value.text || place.field !in parts) return
        active = place.field
        place.field.value = place.value
    }

    /** The window closed: the cursor and the keyboard come back when the writer was typing. */
    fun returnToText() {
        takePlaceBack()
        if (belongsInText) returns += 1
        belongsInText = false
    }

    /** The keyboard changed the text or the cursor of [field]. */
    fun type(field: EditorPart.Field, typed: TextFieldValue) {
        if (typed.text == field.text.text) return moveCursor(field, typed)
        val change = changeBetween(field.text.text, typed.text, typed.selection.end)
        val result = afterTyping(field.text, change, layout, lookOfNextWords(field, change), field.emptyKind)
        // The keyboard keeps the word it is working on only while the text is just what it typed.
        if (result.text.text == typed.text) show(field, result.text, typed, result.emptyKind) else show(field, result)
    }

    /** Whether the selected words, or the next ones typed, have [emphasis]. */
    fun isOn(emphasis: Emphasis): Boolean {
        val selection = active.value.selection
        if (!selection.collapsed) return active.text.has(emphasis, selection.min, selection.max)
        return active.nextWords[emphasis] ?: active.text.lookForTypingAt(selection.min).has(emphasis)
    }

    /** Bold or Italic on the toolbar. */
    fun toggle(emphasis: Emphasis) {
        val field = active
        val selection = field.value.selection
        val isOn = !isOn(emphasis)
        if (selection.collapsed) {
            field.nextWords = field.nextWords + (emphasis to isOn)
        } else {
            show(field, field.text.with(emphasis, selection.min, selection.max, isOn), field.value)
        }
    }

    /** Scene break on the toolbar. */
    fun addSceneBreak() = change { text, selection -> withSceneBreak(text, selection.min, selection.max) }

    /** Whether the cursor is in a list. */
    val isInList: Boolean
        get() = layout == WritingLayout.Prose && active.value.selection.let { areItems(active.text.text, it.min, it.max) }

    /** List on the toolbar. */
    fun toggleList() = change { text, selection -> withListToggled(text, selection.min, selection.max) }

    /** Indent and Outdent on the toolbar of a poem. */
    fun indent(isFurtherIn: Boolean) = change { text, selection -> withIndent(text, selection.min, selection.max, isFurtherIn) }

    /** Stanza on the toolbar of a poem. */
    fun addStanzaBreak() = change { text, selection -> withStanzaBreak(text, selection.min, selection.max) }

    /** In a play: what the paragraph at the cursor is. */
    val playKind: ParagraphKind
        get() = playKindAt(active.text, active.value.selection.max, active.emptyKind)

    /** Scene, Name, Line and Direction on the toolbar of a play. */
    fun setPlayKind(kind: ParagraphKind) =
        change { text, selection -> withPlayKind(text, selection.max, active.emptyKind, kind) }

    /** In a play: the name being typed at the cursor, or null anywhere else. */
    val typedName: String?
        get() {
            if (layout != WritingLayout.Play || playKind != ParagraphKind.Name) return null
            val paragraph = paragraphAt(active.text.text, active.value.selection.max)
            return active.text.text.substring(paragraph.first, paragraph.last)
        }

    /** Puts [name] at the cursor and goes on to the line. */
    fun putName(name: String) = change { text, selection -> withName(text, selection.max, name) }

    /** Gives a character of the play a new name in this chapter. @return how many names changed. */
    fun renameCharacter(oldName: String, newName: String): Int =
        parts.filterIsInstance<EditorPart.Field>().sumOf { field ->
            val (text, count) = withCharacterRenamed(field.text, oldName, newName)
            if (count > 0) show(field, Typed(text, TextRange(field.value.selection.max.coerceAtMost(text.text.length))))
            count
        }

    /** Every footnote the writer can change here, with the number readers see. */
    val notes: List<NoteSpot>
        get() {
            var number = start.notesBefore
            return parts.flatMap { part ->
                val before = number
                number += notesIn(part.asSection())
                if (part is EditorPart.Field) notesOf(part, before) else emptyList()
            }
        }

    /** The number of the first footnote in [field]. */
    internal fun firstNoteOf(field: EditorPart.Field): Int =
        start.notesBefore + parts.takeWhile { it !== field }.sumOf { notesIn(it.asSection()) } + 1

    /** The footnote beside the cursor, or null. */
    val noteHere: NoteSpot?
        get() {
            val place = noteBeside(active.text.text, active.value.selection) ?: return null
            return notes.find { it.field === active && it.place == place }
        }

    /** The number a footnote put at the cursor gets. */
    val nextNoteNumber: Int
        get() = firstNoteOf(active) + active.text.text.take(active.value.selection.max).count { it == FOOTNOTE_SIGN }

    /** Puts a footnote after the selected words, or gives the one at [spot] other [words]. */
    fun setNote(spot: NoteSpot?, words: String) {
        val field = spot?.field ?: active
        val place = spot?.place ?: field.value.selection.max
        show(field, Typed(withNote(field.text, place, isNew = spot == null, words), TextRange(place + 1)))
    }

    /** Takes a footnote out of the text. */
    fun removeNote(spot: NoteSpot) {
        val place = spot.place
        show(spot.field, Typed(spot.field.text.replace(place, place + 1, ""), TextRange(place)))
    }

    /** Where the selected words, or the link at the cursor, go now; null when they are no link. */
    val linkHere: String? get() = linkAt(active.text, active.value.selection).address

    /** Makes the selected words open [address], or plain words again when it is null. */
    fun setLink(address: String?) = change { text, selection -> withLink(text, linkAt(text, selection), address) }

    /** Puts a picture under the paragraph with the cursor, which goes on under the picture. */
    fun addPicture(id: String, alt: String) {
        val field = active
        val paragraph = paragraphAt(field.text.text, field.value.selection.max)
        val before = field.text.replace(paragraph.last, field.text.text.length, "").withoutEmptyEnd()
        val after = field.text.replace(0, paragraph.last, "").withoutEmptyStart()
        field.text = before
        field.value = TextFieldValue(before.text, TextRange(before.text.length))
        val next = EditorPart.Field(after)
        parts = parts.flatMap { if (it === field) listOf(it, EditorPart.Picture(id, alt), next) else listOf(it) }
        active = next
        store()
    }

    /** Changes the words of a picture, or the picture itself. */
    fun changePicture(picture: EditorPart.Picture, id: String = picture.id, alt: String = picture.alt) {
        picture.id = id
        picture.alt = alt
        store()
    }

    /** Takes a picture out; the texts above and under it become one again. */
    fun removePicture(picture: EditorPart.Picture) {
        val index = parts.indexOf(picture)
        val above = parts.getOrNull(index - 1) as? EditorPart.Field ?: return
        val under = parts.getOrNull(index + 1) as? EditorPart.Field ?: return
        val cursor = above.text.text.length
        above.text = joined(listOf(above.text, under.text).filter { it.text.isNotEmpty() })
        above.value = TextFieldValue(above.text.text, TextRange(cursor))
        parts = parts.filter { it !== picture && it !== under }
        active = above
        store()
    }

    /** A button's work on the text with the cursor. */
    private fun change(work: (EditorText, TextRange) -> Typed) {
        val field = active
        show(field, work(field.text, field.value.selection))
    }

    /** Only the cursor or the selection moved. */
    private fun moveCursor(field: EditorPart.Field, typed: TextFieldValue) {
        val old = field.value.selection
        val new = typed.selection
        // A selection may hold a bullet; only a cursor alone never stands in one.
        val rules = if (new.collapsed || layout != WritingLayout.Prose) layout else WritingLayout.Play
        val place = TextRange(
            placeForWords(typed.text, new.start, rules, from = old.start),
            placeForWords(typed.text, new.end, rules, from = old.end),
        )
        if (place != old) {
            field.nextWords = emptyMap()
            field.emptyKind = null
        }
        field.value = typed.copy(selection = place)
    }

    /** The look for words typed now, when a button or an empty page chose one; null to go on as the words before. */
    private fun lookOfNextWords(field: EditorPart.Field, change: TextChange): CharacterLook? {
        if (change.words.isEmpty()) return null
        val firstLook = lookOfFirstWords(field)
        if (field.nextWords.isEmpty()) return firstLook
        val goesOnFrom = firstLook ?: field.text.lookForTypingAt(change.start, change.end)
        return field.nextWords.entries.fold(goesOnFrom) { look, (emphasis, isOn) -> look.with(emphasis, isOn) }
    }

    /** The translation of a heading or a quote starts as one; null once the field has words, or nothing was asked. */
    private fun lookOfFirstWords(field: EditorPart.Field): CharacterLook? =
        start.kind?.takeIf { layout != WritingLayout.Play && field.text.text.isEmpty() }?.let { CharacterLook(kind = it) }

    private fun show(field: EditorPart.Field, typed: Typed) =
        show(field, typed.text, TextFieldValue(typed.text.text, typed.selection), typed.emptyKind)

    /** Puts a changed text on the page and hands it on to be saved. */
    private fun show(field: EditorPart.Field, text: EditorText, value: TextFieldValue, emptyKind: ParagraphKind? = null) {
        val isChanged = text != field.text
        field.text = text
        field.value = value
        field.nextWords = emptyMap()
        field.emptyKind = emptyKind
        if (isChanged) store()
    }

    /** Hands the whole text on to be saved. */
    private fun store() {
        body = markdownOf(parts.map { it.asSection() }, layout)
        onChange(ChapterWords(title, body))
    }
}

private fun notesOf(field: EditorPart.Field, numberBefore: Int): List<NoteSpot> =
    field.text.looks.withIndex().filter { it.value.note != null }.mapIndexed { index, (place, look) ->
        NoteSpot(field, place, numberBefore + index + 1, look.note.orEmpty())
    }

/** The text without the new lines at its end. */
private fun EditorText.withoutEmptyEnd(): EditorText {
    val length = text.trimEnd('\n').length
    return EditorText(text.take(length), looks.take(length))
}

/** The text without the new lines at its start. */
private fun EditorText.withoutEmptyStart(): EditorText {
    val skipped = text.length - text.trimStart('\n').length
    return EditorText(text.drop(skipped), looks.drop(skipped))
}

private fun ChapterSection.asPart(): EditorPart = when (this) {
    is ChapterSection.Written -> EditorPart.Field(text)
    is ChapterSection.Picture -> EditorPart.Picture(id, alt)
    is ChapterSection.Kept -> EditorPart.Kept(markdown)
}

private fun EditorPart.asSection(): ChapterSection = when (this) {
    is EditorPart.Field -> ChapterSection.Written(text)
    is EditorPart.Picture -> ChapterSection.Picture(id, alt)
    is EditorPart.Kept -> ChapterSection.Kept(markdown)
}
