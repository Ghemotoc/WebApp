/*
 * Keeps the story a tablet's menu offers to continue while the tablet turns (APPS-HUB-9; S1-E16-18g).
 * Who calls it: PhoneFrame, once for the whole app.
 * What it calls next: ContinueReadingKeeper, which holds the rules.
 */
package tech.ghemotoc.android.frame

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper

/** Holds the [keeper] for as long as the app's window lives. */
class ContinueReadingViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Knows the story to continue. */
    val keeper = ContinueReadingKeeper(viewModelScope, backend)
}
