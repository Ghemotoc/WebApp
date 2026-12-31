/*
 * A chapter being translated: its title and one field for each paragraph of the original
 * (S1-E16-40; board D09, the website's useTranslationEditor.ts).
 * Who calls it: TranslateChapterModel makes it for the words the account sent.
 * What it calls next: ChapterEditorState for the typing in a field, so bold and italic stay as they
 * are, and TranslationParagraphs.kt in shared/core for what the saved text holds.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import tech.ghemotoc.core.rules.composeTranslation
import tech.ghemotoc.core.rules.splitParagraphs
import tech.ghemotoc.core.rules.translatedCount
import tech.ghemotoc.core.rules.translationFields
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.ui.write.ChapterEditorState
import tech.ghemotoc.ui.write.ChapterSection
import tech.ghemotoc.ui.write.FieldStart
import tech.ghemotoc.ui.write.ParagraphKind
import tech.ghemotoc.ui.write.WritingLayout
import tech.ghemotoc.ui.write.notesIn
import tech.ghemotoc.ui.write.chapterSections

/**
 * One paragraph.
 *
 * @property original its words in the original.
 * @property notesBefore how many footnotes the original has before it.
 * @property field where the translation is typed, or null for a picture, which stays as it is, and
 *   for what the app only shows and the website changes.
 */
class TranslatedParagraph(val original: String, val notesBefore: Int, val field: ChapterEditorState?)

/**
 * The page.
 *
 * @param originalBody the original chapter's text.
 * @param words the translation as it is stored.
 * @param layout what Enter and the buttons at the foot do.
 * @param onChange told the new words after each change; never for only opening the chapter.
 */
@Stable
class TranslationSheet(
    originalBody: String,
    words: ChapterWords,
    val layout: WritingLayout,
    private val onChange: (ChapterWords) -> Unit,
) {
    private val originals = splitParagraphs(originalBody)

    /** What each field holds as it is stored, the fields the app only shows too. */
    private val texts = mutableStateListOf(*translationFields(originals, words.body).toTypedArray())

    /** The title as typed; a title is one line. */
    var title: String by mutableStateOf(words.title)
        private set

    /** The original's paragraphs in order, each with its field. */
    val paragraphs: List<TranslatedParagraph> = paragraphsWithFields()

    /** The field the buttons at the foot work on: the one touched last; null when there is none. */
    var active: ChapterEditorState? by mutableStateOf(paragraphs.firstNotNullOfOrNull { it.field })
        private set

    /** How many paragraphs have a translation. */
    val translated: Int get() = translatedCount(texts)

    /** The writer changed the title. */
    fun typeTitle(typed: String) {
        val oneLine = typed.replace('\n', ' ')
        if (oneLine == title) return
        title = oneLine
        save()
    }

    /** The cursor went into [field]. */
    fun focus(field: ChapterEditorState) {
        active = field
    }

    private fun paragraphsWithFields(): List<TranslatedParagraph> {
        var notesBefore = 0
        return originals.mapIndexed { place, original ->
            val sections = chapterSections(original, layout)
            val field = if (sections.all { it is ChapterSection.Written }) {
                val start = FieldStart(notesBefore, firstKindIn(sections))
                ChapterEditorState(ChapterWords("", texts[place]), layout, start) { write(place, it.body) }
            } else {
                null
            }
            TranslatedParagraph(original, notesBefore, field).also { notesBefore += sections.sumOf { notesIn(it) } }
        }
    }

    /** The field at [place] holds [text] now. */
    private fun write(place: Int, text: String) {
        texts[place] = text
        save()
    }

    /** An empty field goes out with the original's words, as on the website. */
    private fun save() = onChange(ChapterWords(title, composeTranslation(originals, texts)))
}

/** What the first words of a paragraph are, such as a name in a play, so its translation starts as the same. */
private fun firstKindIn(sections: List<ChapterSection>): ParagraphKind? =
    (sections.firstOrNull() as? ChapterSection.Written)?.text?.looks?.firstOrNull()?.kind
