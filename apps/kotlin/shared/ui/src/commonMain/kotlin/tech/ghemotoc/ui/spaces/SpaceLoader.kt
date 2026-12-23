/*
 * One space: what it is, who runs it, its threads, and joining and leaving (S1-E16-24; boards F08
 * to F08f).
 * Who calls it: SpaceViewModel.
 * What it calls next: SpaceRepository, and ThreadListLoader for the threads.
 */
package tech.ghemotoc.ui.spaces

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.forums.ForumRepository
import tech.ghemotoc.ui.forums.ThreadListLoader
import tech.ghemotoc.ui.state.PageLoader

/** A space's page. @property isMember someone is signed in, in the space or not. */
data class SpacePage(val space: SpaceAnswer, val moderators: List<SpaceModeratorAnswer>, val isMember: Boolean)

/** What the member is doing. @property left counts up once they left, so that the question closes. */
data class SpaceActing(val isSaving: Boolean = false, val problem: SpaceProblem? = null, val left: Int = 0)

/** One space. @param slug its address. */
class SpaceLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val spaces: SpaceRepository,
    forums: ForumRepository,
    private val slug: String,
) {
    private val currentActing = MutableStateFlow(SpaceActing())

    /** What the member is doing. */
    val acting: StateFlow<SpaceActing> = currentActing.asStateFlow()

    /** The space and who runs it. */
    val page = PageLoader(scope, signInState) { isMember -> read(isMember) }

    /** Its threads, in the hidden forum each space has. */
    val list = ThreadListLoader(scope, signInState, forums, "space-$slug")

    /** The page still opens when only the moderators don't come. */
    private suspend fun read(isMember: Boolean): DataResult<SpacePage> = coroutineScope {
        val moderators = async { spaces.moderators(slug) }
        spaces.space(slug).map { SpacePage(it, (moderators.await() as? DataResult.Success)?.value.orEmpty(), isMember) }
    }

    /** Joins, or asks the owner. */
    fun join() = save { spaces.join(slug) }

    /** Takes back a request that still waits. */
    fun takeBack() = save { spaces.leave(slug) }

    /** Leaves the space. */
    fun leave() = save(onDone = { currentActing.update { it.copy(left = it.left + 1) } }) { spaces.leave(slug) }

    /** The question was closed, so its problem goes too. */
    fun forgetProblem() = currentActing.update { it.copy(problem = null) }

    /** One change at a time; what the reader may do afterwards comes from the database again. */
    private fun save(onDone: () -> Unit = {}, change: suspend () -> DataResult<*>) {
        if (currentActing.value.isSaving) return
        currentActing.update { it.copy(isSaving = true, problem = null) }
        scope.launch {
            when (val answer = change()) {
                is DataResult.Failure -> currentActing.update { it.copy(problem = spaceProblemFor(answer)) }
                is DataResult.Success -> {
                    onDone()
                    page.refreshQuietly()
                    // Someone who just joined may read threads they couldn't before.
                    list.threads.tryAgain()
                }
            }
            currentActing.update { it.copy(isSaving = false) }
        }
    }
}

/** Keeps a space while a thread is open on top or the phone turns. */
class SpaceViewModel(backend: GhemotocBackend, language: String, slug: String) : ViewModel() {
    /** The space. */
    val space = SpaceLoader(
        viewModelScope,
        backend.session.signInState,
        SpaceRepository(backend.calls),
        ForumRepository(backend.calls, language),
        slug,
    )
}
