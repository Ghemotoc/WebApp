/*
 * Loads one page of the Story Atlas and saves what the writer changes on it (S1-E16-28), with Undo
 * for what can be taken back (S1-E16-113).
 * Who calls it: every page in ui/atlas.
 * What it calls next: the read and the changes it is given, which go to AtlasRepository and
 * AtlasChangeRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__undo__failed

/**
 * Where the last change stands.
 *
 * @property isBusy true while it is being saved.
 * @property failure why it didn't save, or null.
 */
data class AtlasSaving(val isBusy: Boolean = false, val failure: DataResult.Failure? = null)

/**
 * A change that can be taken back for as long as its line stands at the foot of the page.
 *
 * @property words what happened, such as "Removed."
 * @property putBack takes it back.
 */
class AtlasUndo(val words: StringResource, internal val putBack: suspend () -> DataResult<Unit>)

/** Keeps a page while the phone turns. @param read reads the page. */
class AtlasPageModel<T>(backend: GhemotocBackend, read: suspend () -> DataResult<T>) : ViewModel() {
    private val current = MutableStateFlow(AtlasSaving())
    private val currentUndo = MutableStateFlow<AtlasUndo?>(null)

    /** Loads the page. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState, read = read)

    /** The change on its way. */
    val saving: StateFlow<AtlasSaving> = current.asStateFlow()

    /** The last change that can still be taken back, or null. */
    val undo: StateFlow<AtlasUndo?> = currentUndo.asStateFlow()

    /**
     * Saves one change at a time, then reads the page again.
     *
     * @param change sends it.
     * @param onSaved goes on with the answer, such as the ID of what was made.
     */
    fun <Answer> save(change: suspend () -> DataResult<Answer>, onSaved: (Answer) -> Unit = {}) {
        if (current.value.isBusy) return
        current.value = AtlasSaving(isBusy = true)
        viewModelScope.launch {
            when (val answer = change()) {
                is DataResult.Failure -> current.value = AtlasSaving(failure = answer)
                is DataResult.Success -> {
                    current.value = AtlasSaving()
                    loader.reloadAfterChange()
                    onSaved(answer.value)
                }
            }
        }
    }

    /**
     * Saves a change and offers to take it back, as the website does in place of asking first.
     *
     * @param words what the line says once it is saved.
     * @param putBack takes the change back with what [change] answered, such as the deleted row.
     */
    fun <Answer> saveWithUndo(
        words: StringResource,
        change: suspend () -> DataResult<Answer>,
        putBack: suspend (Answer) -> DataResult<Unit>,
        onSaved: () -> Unit = {},
    ) = save(change) { answer ->
        currentUndo.value = AtlasUndo(words) { putBack(answer) }
        onSaved()
    }

    /** Undo. When it doesn't go through, the line says so and still offers it, so nothing is lost without a connection. */
    fun takeBack(offer: AtlasUndo) {
        currentUndo.value = null
        viewModelScope.launch {
            when (offer.putBack()) {
                is DataResult.Failure -> currentUndo.value = AtlasUndo(Res.string.common__undo__failed, offer.putBack)
                is DataResult.Success -> loader.reloadAfterChange()
            }
        }
    }

    /** The line with Undo has gone; the change stays. */
    fun undoGone() {
        currentUndo.value = null
    }

    /** The writer has seen why it didn't save, or closed the window that says so. */
    fun failureSeen() {
        current.value = current.value.copy(failure = null)
    }
}
