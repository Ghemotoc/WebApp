/*
 * Keeps a chapter that is being translated, with its original (S1-E16-40; board D09).
 * Who calls it: TranslateChapterScreen.
 * What it calls next: StoryLanguagesRepository for the original. The saving and the publishing are
 * ChapterEditorViewModel's, the same as for any chapter.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import tech.ghemotoc.data.ChapterSaver
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TranslationSource
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.write.WritingLayout
import tech.ghemotoc.ui.write.writingLayoutOf

/** The original, and the page made of it. @param code the translated chapter. */
class TranslateChapterModel(backend: GhemotocBackend, code: String) : ViewModel() {
    /** Loads the original. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.storyLanguages.source(code) }

    private var page: Pair<Int, TranslationSheet>? = null

    /**
     * The page for [sheet]; a new one only when its words came from somewhere else than the keyboard,
     * such as another device or an earlier version.
     */
    fun pageFor(sheet: ChapterSheet.Open, source: TranslationSource, saver: ChapterSaver): TranslationSheet {
        page?.let { (edition, state) -> if (edition == sheet.edition) return state }
        val layout = writingLayoutOf(sheet.place.layout) ?: WritingLayout.Prose
        val state = TranslationSheet(source.original.body, sheet.words, layout) { words -> saver.type { words } }
        page = sheet.edition to state
        return state
    }
}
