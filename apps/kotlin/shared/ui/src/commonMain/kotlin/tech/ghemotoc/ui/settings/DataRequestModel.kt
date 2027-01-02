/*
 * What Data requests knows: the requests, and the yes or no or the file the member pressed last
 * (S1-E16-100; the website's useMyDataRequests, story S1-E11-09).
 * Who calls it: DataRequestsScreen. DataRequestModelTest covers it.
 * What it calls next: DataRequestRepository.
 */
package tech.ghemotoc.ui.settings

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataRequest
import tech.ghemotoc.data.DataRequestFile
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.noLongerWaits
import tech.ghemotoc.ui.library.LibraryPageLoader

/** What didn't work. */
enum class DataRequestProblem {
    /** The yes or no didn't arrive. */
    NotSaved,

    /** Nobody waits for the yes or no any more. */
    NoLongerWaits,

    /** The file didn't open. */
    NotOpened,
}

/**
 * The member's last press.
 *
 * @property reference the request it was about, or null before the first.
 * @property isSending true while a yes or no is on its way; no other can be sent meanwhile.
 */
data class DataRequestStep(
    val reference: String? = null,
    val isSending: Boolean = false,
    val problem: DataRequestProblem? = null,
)

/** Keeps the requests while the phone turns. */
class DataRequestViewModel(backend: GhemotocBackend) : ViewModel() {
    /** The steps. */
    val model = DataRequestModel(viewModelScope, backend)
}

/** The steps. */
class DataRequestModel(private val scope: CoroutineScope, private val backend: GhemotocBackend) {
    /** The requests. */
    val loader = LibraryPageLoader(scope, backend.session.signInState) { backend.dataRequests.requests() }

    private val current = MutableStateFlow(DataRequestStep())

    /** What the page draws beside the request that was pressed. */
    val step: StateFlow<DataRequestStep> = current.asStateFlow()

    /** Sends the yes or no once, then reads the requests again: the question is gone from this one. */
    fun answer(request: DataRequest, isMine: Boolean) {
        if (current.value.isSending) return
        current.value = DataRequestStep(request.reference, isSending = true)
        scope.launch {
            val answer = backend.dataRequests.answer(request.reference, isMine)
            val problem = (answer as? DataResult.Failure)?.let {
                if (it.noLongerWaits) DataRequestProblem.NoLongerWaits else DataRequestProblem.NotSaved
            }
            current.value = DataRequestStep(request.reference, problem = problem)
            // The page is out of date after an answer, and also when nobody waits for one any more.
            if (problem != DataRequestProblem.NotSaved) loader.reloadAfterChange()
        }
    }

    /** Asks for the address of [file], which works for one minute, and hands it to [onAddress]. */
    fun open(request: DataRequest, file: DataRequestFile, onAddress: (String) -> Unit) {
        scope.launch {
            when (val answer = backend.dataRequests.address(file)) {
                is DataResult.Success -> onAddress(answer.value)
                is DataResult.Failure -> showNotOpened(request)
            }
        }
    }

    /** A yes or no on its way keeps its place: its own answer comes in a moment. */
    private fun showNotOpened(request: DataRequest) {
        if (current.value.isSending) return
        current.value = DataRequestStep(request.reference, problem = DataRequestProblem.NotOpened)
    }
}
