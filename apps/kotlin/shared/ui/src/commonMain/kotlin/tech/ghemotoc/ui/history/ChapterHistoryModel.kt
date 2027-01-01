/*
 * Keeps the earlier versions of a chapter, and the one that is open (S1-E16-40; boards D20 and D20b).
 * Who calls it: ChapterHistoryScreen.
 * What it calls next: ChapterHistoryRepository for the list and the words; ChapterSaver to bring a
 * version back. The saver is the editor's own one, so the editor shows the words that came back.
 */
package tech.ghemotoc.ui.history

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.ChapterSaver
import tech.ghemotoc.data.ChapterVersion
import tech.ghemotoc.data.ChapterWords
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.RestoreAnswer
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.library.LibraryPageLoader

/**
 * The version on show.
 *
 * @property words its title and text, once they are here.
 * @property isBusy it is on its way back into the draft.
 * @property answer why the last try didn't bring it back, or null.
 */
data class OpenVersion(
    val version: ChapterVersion,
    val words: ScreenState<ChapterWords> = ScreenState.Loading,
    val isBusy: Boolean = false,
    val answer: RestoreAnswer? = null,
)

/** The page's state. @param code the chapter. */
class ChapterHistoryModel(private val backend: GhemotocBackend, code: String) : ViewModel() {
    /** Loads the list. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.chapterHistory.versions(code) }

    /** The chapter itself, which must be saved before a version takes its place. */
    val saver: ChapterSaver = backend.writingDesk.open(code)

    private val shown = MutableStateFlow<OpenVersion?>(null)
    private var reading: Job? = null

    /** The version on show, or null. */
    val open: StateFlow<OpenVersion?> = shown.asStateFlow()

    /** Shows [version] and reads its words. */
    fun show(version: ChapterVersion) {
        shown.value = OpenVersion(version)
        reading?.cancel()
        reading = viewModelScope.launch {
            val words = when (val answer = backend.chapterHistory.words(version.id)) {
                is DataResult.Success -> ScreenState.Ready(answer.value)
                is DataResult.Failure -> ScreenState.Problem(answer.problem)
            }
            shown.value = shown.value?.copy(words = words)
        }
    }

    /** Back to the list. */
    fun close() {
        reading?.cancel()
        shown.value = null
    }

    /** Puts the version on show in the draft. @param onDone called once it is there. */
    fun restore(onDone: () -> Unit) {
        val asked = shown.value ?: return
        val words = (asked.words as? ScreenState.Ready)?.value ?: return
        if (asked.isBusy) return
        shown.value = asked.copy(isBusy = true, answer = null)
        viewModelScope.launch {
            val answer = saver.restore(asked.version, words.title)
            if (answer is RestoreAnswer.Restored) {
                close()
                onDone()
            } else {
                shown.value = shown.value?.copy(isBusy = false, answer = answer)
            }
        }
    }

    override fun onCleared() = backend.writingDesk.leave(saver)
}
