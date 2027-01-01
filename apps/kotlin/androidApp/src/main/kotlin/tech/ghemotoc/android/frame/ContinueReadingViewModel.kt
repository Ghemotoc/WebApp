/*
 * Keeps the story that a phone's bar and a tablet's menu offer to continue while the device turns
 * (APPS-HUB-9; S1-E16-18g; S1-E16-48).
 * Who calls it: PhoneFrame, once for the whole app.
 * What it calls next: ContinueReadingKeeper, which holds the rules.
 */
package tech.ghemotoc.android.frame

import androidx.compose.runtime.Composable
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.continuing.ContinueReadingKeeper
import tech.ghemotoc.ui.continuing.FollowReading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute

/** Holds the [keeper] for as long as the app's window lives. */
class ContinueReadingViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Knows the story to continue. */
    val keeper = ContinueReadingKeeper(viewModelScope, backend)
}

/** The app's one keeper, moved on each time the reader closes. @param route the open screen, or null for a page's first one. */
@Composable
internal fun rememberContinueReading(route: AppRoute?): ContinueReadingKeeper {
    val backend = LocalGhemotocBackend.current
    val keeper = viewModel { ContinueReadingViewModel(backend) }.keeper
    FollowReading(route, keeper)
    return keeper
}
