/*
 * Keep the Library's pages while the phone turns or another screen is on top (APPS-LIB-1).
 * Who calls it: each Library screen, one per page.
 * What it calls next: the loaders and models, which hold the rules and can be tested without a phone.
 */
package tech.ghemotoc.ui.library

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState

/** The Library tab. */
class LibraryViewModel(backend: GhemotocBackend) : ViewModel() {
    private val repository = LibraryRepository(backend.calls)

    /** Loads the tab; a visitor sees what a library is for. */
    val loader = LibraryPageLoader<LibraryContent>(
        scope = viewModelScope,
        signInState = backend.session.signInState,
        whenSignedOut = ScreenState.Ready(LibraryContent.SignedOut),
    ) { repository.library() }

    /** The New shelf sheet. */
    val newShelf = NewShelfModel(viewModelScope, repository, onMade = loader::reloadAfterChange)
}

/** One bookshelf. */
class ShelfViewModel(backend: GhemotocBackend, shelfId: String) : ViewModel() {
    /** Its state and actions. */
    val model = ShelfModel(viewModelScope, backend.session.signInState, LibraryRepository(backend.calls), shelfId)
}

/** Edit shelf. */
class EditShelfViewModel(backend: GhemotocBackend, shelfId: String) : ViewModel() {
    /** Its state and actions. */
    val model = EditShelfModel(viewModelScope, backend.session.signInState, LibraryRepository(backend.calls), shelfId)
}

/** Reading, Saved for later or Finished. */
class LibraryListViewModel(backend: GhemotocBackend, list: OwnList) : ViewModel() {
    /** Its state. */
    val model = LibraryListModel(viewModelScope, backend.session.signInState, LibraryRepository(backend.calls), list)
}

/** What the member follows. */
class FollowingViewModel(backend: GhemotocBackend) : ViewModel() {
    private val repository = LibraryRepository(backend.calls)

    /** Loads the page. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { repository.follows() }
}
