/*
 * Keeps Home's content while the phone turns or another tab is open (APPS-HUB-1).
 * Who calls it: HomeScreen, one per app language.
 * What it calls next: HomeLoader, which holds the rules.
 */
package tech.ghemotoc.ui.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.launch
import tech.ghemotoc.data.GhemotocBackend

/** Holds Home's [loader] for as long as the tab lives. */
class HomeViewModel(backend: GhemotocBackend, interfaceLanguage: String) : ViewModel() {
    private val repository = HomeRepository(backend.calls, backend::noticeOnHome)

    /** Loads and refreshes Home. */
    val loader = HomeLoader(
        scope = viewModelScope,
        signInState = backend.session.signInState,
        repository = repository,
        interfaceLanguage = interfaceLanguage,
    )

    /** Hides the tips at once and for good. If the database can't be reached, they come back later. */
    fun hideTips() {
        loader.change { home -> if (home is HomeContent.Member) home.copy(hasTips = false) else home }
        viewModelScope.launch { repository.hideTips() }
    }
}
