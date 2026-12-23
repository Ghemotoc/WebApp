/*
 * The view model for a story page (APPS-3): the pattern every screen's view model copies.
 * Who calls it: the story page screen in :shared:ui (area builders: Hub and Read).
 * What it calls next: StoryRepository.storyPage().
 *
 * One view model per screen, holding a ScreenStateLoader on viewModelScope, so the state
 * survives rotation on Android and the call stops when the screen goes away.
 */
package tech.ghemotoc.data

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.StateFlow
import tech.ghemotoc.core.api.StoryPageAnswer

/** Loads and holds one story page. */
class StoryPageViewModel(private val stories: StoryRepository) : ViewModel() {
    private val loader = ScreenStateLoader<StoryPageAnswer>(viewModelScope)

    /** What the story page shows. */
    val state: StateFlow<ScreenState<StoryPageAnswer>> = loader.state

    /** Opens the story [storySlug]; call it again for Try again. */
    fun open(storySlug: String) {
        loader.load { stories.storyPage(storySlug) }
    }
}
