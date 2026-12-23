/*
 * Loads one page of the Story Atlas and saves what the writer changes on it (S1-E16-28).
 * Who calls it: every page in ui/atlas.
 * What it calls next: the read and the changes it is given, which go to AtlasRepository.
 */
package tech.ghemotoc.ui.atlas

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.library.LibraryPageLoader

/**
 * Where the last change stands.
 *
 * @property isBusy true while it is being saved.
 * @property failure why it didn't save, or null.
 */
data class AtlasSaving(val isBusy: Boolean = false, val failure: DataResult.Failure? = null)

/** Keeps a page while the phone turns. @param read reads the page. */
class AtlasPageModel<T>(backend: GhemotocBackend, read: suspend () -> DataResult<T>) : ViewModel() {
    private val current = MutableStateFlow(AtlasSaving())

    /** Loads the page. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState, read = read)

    /** The change on its way. */
    val saving: StateFlow<AtlasSaving> = current.asStateFlow()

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

    /** The writer has seen why it didn't save, or closed the window that says so. */
    fun failureSeen() {
        current.value = current.value.copy(failure = null)
    }
}
