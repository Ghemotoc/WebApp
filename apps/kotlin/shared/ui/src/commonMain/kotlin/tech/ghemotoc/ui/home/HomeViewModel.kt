/*
 * Keeps Home's content while the phone turns or another tab is open (APPS-HUB-1).
 * Who calls it: HomeScreen, one per app language.
 * What it calls next: HomeLoader, which holds the rules.
 */
package tech.ghemotoc.ui.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import tech.ghemotoc.data.GhemotocBackend

/** Holds Home's [loader] for as long as the tab lives. */
class HomeViewModel(backend: GhemotocBackend, interfaceLanguage: String) : ViewModel() {
    /** Loads and refreshes Home. */
    val loader = HomeLoader(
        scope = viewModelScope,
        signInState = backend.session.signInState,
        repository = HomeRepository(backend.calls),
        interfaceLanguage = interfaceLanguage,
    )
}
