/*
 * The chapter on the editor's page while the writer types (S1-E16-13).
 * Who calls it: ChapterEditorViewModel makes one for each text it opens; the page and the toolbar
 * draw it and change it.
 * What it calls next: TypingRules.kt for each change, ChapterParagraphs.kt to read and store the
 * text, and [onChange], which hands the words to ChapterSaver.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.TextFieldValue
import tech.ghemotoc.data.ChapterWords

/** The layout whose lines are kept as they are typed. */
internal const val POEM_LAYOUT = "poem"

/** One part of the page. */
sealed interface EditorPart {
    /** Something the app only shows, such as a picture or a list. */
    data class Kept(val markdown: String) : EditorPart

    /** A text field. @property value what the field holds; @property text the same with its looks. */
    @Stable
    class Field internal constructor(first: EditorText) : EditorPart {
        var text: EditorText by mutableStateOf(first)
            internal set
        var value: TextFieldValue by mutableStateOf(TextFieldValue(first.text))
            internal set

        /** What Bold or Italic was set to with nothing selected: it counts for the next words. */
        internal var nextWords: Map<Emphasis, Boolean> by mutableStateOf(emptyMap())
    }
}

/**
 * The page.
 *
 * @param words the chapter as it is stored.
 * @param isPoem whether each new line counts.
 * @param onChange told the new words after each change; never for only opening the chapter.
 */
@Stable
class ChapterEditorState(
    words: ChapterWords,
    private val isPoem: Boolean,
    private val onChange: (ChapterWords) -> Unit,
) {
    /** The title as typed. */
    var title: String by mutableStateOf(words.title)
        private set

    /** The text fields, with what the app only shows between them. */
    val parts: List<EditorPart> = chapterSections(words.body, isPoem).map { section ->
        when (section) {
            is ChapterSection.Written -> EditorPart.Field(section.text)
            is ChapterSection.Kept -> EditorPart.Kept(section.markdown)
        }
    }

    /** The field the toolbar works on: the one touched last. */
    var active: EditorPart.Field by mutableStateOf(parts.filterIsInstance<EditorPart.Field>().last())
        private set

    /** The whole text as it is stored. Until the first change it is exactly what came in. */
    var body: String by mutableStateOf(words.body)
        private set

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

    /** The keyboard changed the text or the cursor of [field]. */
    fun type(field: EditorPart.Field, typed: TextFieldValue) {
        if (typed.text == field.text.text) return moveCursor(field, typed)
        val change = changeBetween(field.text.text, typed.text, typed.selection.end)
        val result = afterTyping(field.text, change, isPoem, lookOfNextWords(field, change))
        // The keyboard keeps the word it is working on only while the text is just what it typed.
        val isAsTyped = result.text.text == typed.text
        val value = if (isAsTyped) typed else TextFieldValue(result.text.text, result.selection)
        show(field, result.text, value)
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
    fun addSceneBreak() {
        val selection = active.value.selection
        val result = withSceneBreak(active.text, selection.min, selection.max)
        show(active, result.text, TextFieldValue(result.text.text, result.selection))
    }

    /** Only the cursor or the selection moved. */
    private fun moveCursor(field: EditorPart.Field, typed: TextFieldValue) {
        val old = field.value.selection
        val new = typed.selection
        val text = typed.text
        val place = TextRange(
            outOfGap(text, new.start, isPoem, isForward = new.start > old.start),
            outOfGap(text, new.end, isPoem, isForward = new.end > old.end),
        )
        if (place != old) field.nextWords = emptyMap()
        field.value = typed.copy(selection = place)
    }

    /** The look for words typed now, when Bold or Italic was pressed for them; else null. */
    private fun lookOfNextWords(field: EditorPart.Field, change: TextChange): CharacterLook? {
        if (field.nextWords.isEmpty() || change.words.isEmpty()) return null
        return field.nextWords.entries.fold(field.text.lookForTypingAt(change.start, change.end)) { look, (emphasis, isOn) ->
            look.with(emphasis, isOn)
        }
    }

    /** Puts a changed text on the page and hands it on to be saved. */
    private fun show(field: EditorPart.Field, text: EditorText, value: TextFieldValue) {
        val isChanged = text != field.text
        field.text = text
        field.value = value
        field.nextWords = emptyMap()
        if (!isChanged) return
        body = markdownOf(parts.map { it.asSection() }, isPoem)
        onChange(ChapterWords(title, body))
    }
}

private fun EditorPart.asSection(): ChapterSection = when (this) {
    is EditorPart.Field -> ChapterSection.Written(text)
    is EditorPart.Kept -> ChapterSection.Kept(markdown)
}
