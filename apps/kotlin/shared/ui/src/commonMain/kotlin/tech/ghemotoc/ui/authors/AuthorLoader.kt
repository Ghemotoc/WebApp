/*
 * Loads a classic writer's page, then their other works 20 at a time (S1-E16-111).
 * Who calls it: AuthorViewModel, one per screen, so leaving the screen stops the calls.
 * What it calls next: PageLoader and PagedLoader, with AuthorRepository for the calls.
 */
package tech.ghemotoc.ui.authors

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.state.Listed
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.state.PagedLoader
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** Which works are listed. @property kind one kind of work, or null for every kind. */
data class WorksRequest(val authorId: String, val kind: String? = null)

/** The page and its list. */
class AuthorLoader(
    scope: CoroutineScope,
    signInState: Flow<SignInState>,
    repository: AuthorRepository,
    slug: String,
) {
    /** The page. What a reader may see depends on their age, so a new sign-in reads it again. */
    val page = PageLoader(scope, signInState) { repository.page(slug) }

    /** The other works, once the page says whose. */
    val works = PagedLoader<WorksRequest, StoryCardAnswer>(
        scope,
        signInState,
        idOf = { it.id },
    ) { request, _, offset ->
        repository.works(request.authorId, request.kind, offset).map { Listed(it.total, it.stories) }
    }

    init {
        scope.launch {
            // The list starts when the page arrives, and again only when it is another writer.
            page.state
                .map { (it as? ScreenState.Ready)?.value?.id }
                .distinctUntilChanged()
                .collect { id -> if (id != null) works.show(WorksRequest(id)) }
        }
    }

    /** Lists one kind of work, or every kind with null. */
    fun showKind(kind: String?) {
        val shown = works.request.value ?: return
        works.show(shown.copy(kind = kind))
    }
}

/** Keeps the page while a story is open on top or the phone turns. */
class AuthorViewModel(backend: GhemotocBackend, slug: String) : ViewModel() {
    /** The page's loading rules and state. */
    val author = AuthorLoader(viewModelScope, backend.session.signInState, AuthorRepository(backend.calls), slug)
}
