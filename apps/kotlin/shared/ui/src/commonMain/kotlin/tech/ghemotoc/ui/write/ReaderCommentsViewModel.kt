/*
 * What the Comments on the chapters screen holds: the picked story, the comments read so far and
 * the next page (S1-E16-102).
 * Who calls it: ReaderCommentsScreen.
 * What it calls next: ReaderCommentsRepository.
 */
package tech.ghemotoc.ui.write

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.library.LibraryPageLoader

/** Where "Show older" stands. */
enum class OlderComments { Ready, Loading, Failed }

/** The story picked in the list, by its slug; null for every story. */
data class PickedStory(val slug: String?)

/** The screen's state. */
class ReaderCommentsViewModel(private val backend: GhemotocBackend) : ViewModel() {
    private val picked = MutableStateFlow(PickedStory(null))
    private val currentOlder = MutableStateFlow(OlderComments.Ready)

    /** The story picked. */
    val story: StateFlow<PickedStory> = picked.asStateFlow()

    /** Where "Show older" stands. */
    val older: StateFlow<OlderComments> = currentOlder.asStateFlow()

    /** The comments shown; the first page, then the older ones added to it. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) {
        backend.readerComments.page(after = null, storySlug = picked.value.slug)
    }

    /** Another story, or null for every story: its own first page. */
    fun pickStory(storySlug: String?) {
        if (storySlug == picked.value.slug) return
        picked.value = PickedStory(storySlug)
        currentOlder.value = OlderComments.Ready
        loader.tryAgain()
    }

    /** "Show older": adds the next page under what is shown. */
    fun showOlder() {
        val shown = loader.content ?: return
        if (currentOlder.value == OlderComments.Loading) return
        currentOlder.value = OlderComments.Loading
        val storySlug = picked.value.slug
        viewModelScope.launch {
            val next = backend.readerComments.page(shown.comments.lastOrNull(), storySlug)
            // Another story was picked meanwhile: this page belongs to the old list.
            if (storySlug != picked.value.slug) return@launch
            if (next is DataResult.Success) {
                loader.update { it.copy(comments = it.comments + next.value.comments, hasMore = next.value.hasMore) }
                currentOlder.value = OlderComments.Ready
            } else {
                currentOlder.value = OlderComments.Failed
            }
        }
    }
}
