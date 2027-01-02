/*
 * What the editor keeps while the phone turns: the text being typed and where the chapter stands
 * (S1-E16-13, S1-E16-14).
 * Who calls it: ChapterEditorScreen.
 * What it calls next: ChapterSaver for the text, ChapterPublisher for the Publish window, and
 * EditorTools for the other windows.
 */
package tech.ghemotoc.ui.write

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlin.time.Clock
import kotlinx.coroutines.launch
import tech.ghemotoc.core.rules.LayoutTextWords
import tech.ghemotoc.data.ChapterPictureRepository
import tech.ghemotoc.data.ChapterPublisher
import tech.ghemotoc.data.ChapterSaver
import tech.ghemotoc.data.ChapterSheet
import tech.ghemotoc.data.ChapterStage
import tech.ghemotoc.data.PublishStep
import tech.ghemotoc.data.PublishingPage
import tech.ghemotoc.data.WritingDesk
import tech.ghemotoc.data.draftOf
import tech.ghemotoc.ui.recipes.LayoutPage

/**
 * Keeps the chapter open while the phone turns, and hands it back when the screen closes.
 *
 * @param onTyped called at each change of the text: a phone's keyboard gives the page no touches, and
 *   somebody who types is there (S1-E16-95).
 */
class ChapterEditorViewModel(
    private val desk: WritingDesk,
    pictures: ChapterPictureRepository,
    code: String,
    private val onTyped: () -> Unit = { },
) : ViewModel() {
    /** Saves what is typed. */
    val saver: ChapterSaver = desk.open(code)

    /** Publishes it; its page says where the chapter stands. */
    val publisher: ChapterPublisher = desk.publisher(saver)

    /** The windows over the page, and the pictures on it. */
    val tools = EditorTools(desk.shaper(saver), pictures, viewModelScope)

    private var page: Pair<Int, ChapterEditorState>? = null
    private var layoutPage: Pair<Int, LayoutPage>? = null

    init {
        readStanding()
    }

    /** The page for [sheet]; a new one only when its words came from somewhere else than the keyboard. */
    fun pageFor(sheet: ChapterSheet.Open): ChapterEditorState {
        page?.let { (edition, state) -> if (edition == sheet.edition) return state }
        val layout = writingLayoutOf(sheet.place.layout) ?: WritingLayout.Prose
        val state = ChapterEditorState(sheet.words, layout) { words ->
            onTyped()
            saver.type { words }
        }
        page = sheet.edition to state
        return state
    }

    /**
     * The same for a recipe or a how-to.
     *
     * @param words what its text is written with.
     * @return null when this version of the app can't read its fields.
     */
    internal fun layoutPageFor(sheet: ChapterSheet.Open, words: LayoutTextWords): LayoutPage? {
        layoutPage?.let { (edition, state) -> if (edition == sheet.edition) return state }
        val stored = draftOf(sheet.place.layout, sheet.words.fields) ?: return null
        val state = LayoutPage(sheet.words, stored, words) { kept ->
            onTyped()
            saver.type { kept }
        }
        layoutPage = sheet.edition to state
        return state
    }

    /** Reads where the chapter stands: when the editor opens, and for Try again. */
    fun readStanding() {
        viewModelScope.launch { publisher.load() }
    }

    /** The Publish window opens: reads again what couldn't be read, or what its own time has changed. */
    fun openPublishing() {
        val chapter = (publisher.page.value as? PublishingPage.Open)?.chapter
        val hasGoneOut = chapter?.stage == ChapterStage.Scheduled && chapter.scheduledFor.let { it == null || it <= Clock.System.now() }
        if (publisher.page.value is PublishingPage.Problem || hasGoneOut) readStanding()
    }

    /** Carries out [step], and calls [onDone] when the chapter stands as it asked. */
    fun publish(step: PublishStep, onDone: () -> Unit) {
        viewModelScope.launch { if (publisher.run(step)) onDone() }
    }

    override fun onCleared() = desk.leave(saver)
}
