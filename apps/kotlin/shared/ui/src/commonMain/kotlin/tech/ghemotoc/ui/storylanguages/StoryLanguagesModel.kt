/*
 * Keeps the languages of a story, and adds one (S1-E16-40; board D08).
 * Who calls it: StoryLanguagesScreen.
 * What it calls next: StoryLanguagesRepository; OwnStoryRepository for the languages a story can have.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.LanguageAnswer
import tech.ghemotoc.data.StoryEditions
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.library.LibraryPageLoader

/** Where a change to a language stands. */
sealed interface LanguageChange {
    /** Nothing on its way. */
    data object None : LanguageChange

    /** Sent, not answered yet. */
    data object Busy : LanguageChange

    /** It didn't happen. @property answer why. */
    data class Refused(val answer: LanguageAnswer) : LanguageChange
}

/** The page. @property codes every language a story can have; empty when the list couldn't be read. */
data class LanguagesPage(val editions: StoryEditions, val codes: List<String>) {
    /** The languages that can still be added. */
    val free: List<String> get() = codes - editions.editions.map { it.languageCode }.toSet()

    /** The story has as many languages as it may have. */
    val isFull: Boolean get() = editions.editions.size >= editions.mostLanguages
}

/** The page's state. @param storySlug the original's address. */
class StoryLanguagesModel(private val backend: GhemotocBackend, private val storySlug: String) : ViewModel() {
    /** Loads the languages of the story. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { read() }

    private val change = MutableStateFlow<LanguageChange>(LanguageChange.None)

    /** Where adding a language stands. */
    val adding: StateFlow<LanguageChange> = change.asStateFlow()

    /** Adds a language. @param onDone gets the new edition's address. */
    fun add(languageCode: String, title: String, blurb: String, onDone: (String) -> Unit) {
        if (change.value == LanguageChange.Busy) return
        change.value = LanguageChange.Busy
        viewModelScope.launch {
            val answer = backend.storyLanguages.add(storySlug, languageCode, title.trim(), blurb.trim())
            val slug = (answer as? LanguageAnswer.Done)?.slug
            change.value = if (slug == null) LanguageChange.Refused(answer) else LanguageChange.None
            if (slug != null) {
                loader.reloadAfterChange()
                onDone(slug)
            }
        }
    }

    /** The window opens or closes: what went wrong before no longer counts. */
    fun startOver() {
        if (change.value != LanguageChange.Busy) change.value = LanguageChange.None
    }

    /** The editions, and beside them the names to pick from. Without the names the page still opens. */
    private suspend fun read(): DataResult<LanguagesPage> = coroutineScope {
        val codes = async { (backend.ownStories.languageCodes() as? DataResult.Success)?.value.orEmpty() }
        backend.storyLanguages.editions(storySlug).map { LanguagesPage(it, codes.await()) }
    }
}
