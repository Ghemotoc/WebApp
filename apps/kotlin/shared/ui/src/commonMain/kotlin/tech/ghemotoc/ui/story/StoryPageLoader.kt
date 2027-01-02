/*
 * Loads a story and does what the reader asks on its page (APPS-HUB-2).
 * Who calls it: StoryScreenViewModel, one per screen, so leaving the screen stops the calls.
 * What it calls next: PageLoader for loading, StoryPageRepository for the calls.
 */
package tech.ghemotoc.ui.story

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/** What one line at the foot of the page says. */
sealed interface StoryNotice {
    /** The shelf didn't change. */
    data object ShelfNotSaved : StoryNotice

    /** The follow didn't change. */
    data object FollowNotSaved : StoryNotice

    /** This account can't follow. */
    data object FollowNotAllowed : StoryNotice

    /** The like didn't change. */
    data object LikeNotSaved : StoryNotice

    /** This account can't like. */
    data object LikeNotAllowed : StoryNotice

    /** The thank-you didn't go. */
    data object ThanksNotSent : StoryNotice

    /** This account can't thank yet. */
    data object ThanksNotActive : StoryNotice

    /** The reader saved a downloaded classic (board B29j). */
    data class FileSaved(val fileName: String) : StoryNotice
}

/** Where the answer to the question in front of a work has got to. */
enum class GateStep { Asking, Saving, Failed }

/**
 * One story's page.
 *
 * @param scope runs the calls.
 * @param signInState from SessionRepository.
 * @param storySlug the story's address.
 * @param onFollowed the reader now follows the story (S1-E16-42).
 */
class StoryPageLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: StoryPageRepository,
    private val storySlug: String,
    private val onFollowed: () -> Unit = {},
) {
    /** The page's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> repository.page(storySlug, isMember) }

    private val currentNotice = MutableStateFlow<StoryNotice?>(null)
    private val currentGateStep = MutableStateFlow(GateStep.Asking)
    private var isSaving = false
    private var hasAskedAround = false
    private val currentAround = MutableStateFlow(StoryAround())

    /** Reads the chapters of a classic for its file. */
    val downloads get() = repository.downloads

    /** The line to show, or null. */
    val notice: StateFlow<StoryNotice?> = currentNotice.asStateFlow()

    /** How far the reader's answer has got. */
    val gateStep: StateFlow<GateStep> = currentGateStep.asStateFlow()

    /** Ranks, lists and suggestions; empty until [readAround] has answered. */
    val around: StateFlow<StoryAround> = currentAround.asStateFlow()

    /**
     * Reads what stands around the story, once. The page calls it when the story is on screen, so
     * the text never waits for it.
     */
    fun readAround() {
        if (hasAskedAround) return
        hasAskedAround = true
        scope.launch { currentAround.value = repository.around(storySlug) }
    }

    /** The reader picked another language: the story opens in it from now on. */
    fun languagePicked(editionSlug: String) {
        val story = loader.page?.story ?: return
        scope.launch { repository.chooseLanguage(story, editionSlug) }
    }

    /** Thanks the writer. */
    fun thank() = save {
        when (repository.thank(storySlug)) {
            ThanksOutcome.SENT -> loader.change { it.copy(library = it.library?.copy(thanksSent = true)) }
            ThanksOutcome.NOT_ACTIVE -> currentNotice.value = StoryNotice.ThanksNotActive
            ThanksOutcome.FAILED -> currentNotice.value = StoryNotice.ThanksNotSent
        }
    }

    /** The reader saved a file of this story. */
    fun fileSaved(fileName: String) {
        currentNotice.value = StoryNotice.FileSaved(fileName)
    }

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    /** Puts the story on [shelf], or takes it off the library with null. */
    fun pickShelf(shelf: LibraryShelf?) = save {
        when (val answer = repository.setShelf(storySlug, shelf)) {
            is DataResult.Failure -> currentNotice.value = StoryNotice.ShelfNotSaved
            is DataResult.Success -> loader.change { page ->
                page.copy(library = (page.library ?: StoryLibrary()).copy(shelf = answer.value))
            }
        }
    }

    /** Follows the story, or stops following it. */
    fun follow(shouldFollow: Boolean) = save {
        when (val answer = repository.setFollow(storySlug, shouldFollow)) {
            is DataResult.Success -> {
                loader.change { it.copy(follow = answer.value) }
                if (shouldFollow) onFollowed()
            }
            is DataResult.Failure -> {
                val isRefused = answer.problem == DataProblem.NotAllowed
                currentNotice.value = if (isRefused) StoryNotice.FollowNotAllowed else StoryNotice.FollowNotSaved
            }
        }
    }

    /** Likes the story, or takes the like back. */
    fun like(shouldLike: Boolean) = save {
        when (val answer = repository.setLike(storySlug, shouldLike)) {
            is DataResult.Success -> loader.change { it.copy(like = answer.value) }
            is DataResult.Failure -> {
                val isRefused = answer.problem == DataProblem.NotAllowed
                currentNotice.value = if (isRefused) StoryNotice.LikeNotAllowed else StoryNotice.LikeNotSaved
            }
        }
    }

    /** Runs one change at a time, so a double tap saves once. */
    private fun save(change: suspend () -> Unit) {
        if (isSaving) return
        isSaving = true
        scope.launch {
            change()
            isSaving = false
        }
    }

    /**
     * The reader answered the question in front of the work.
     *
     * @param acceptance the words they accepted, for a historical document.
     */
    fun openWork(acceptance: HistoricalAcceptance?) {
        val page = loader.page ?: return
        if (currentGateStep.value == GateStep.Saving) return
        currentGateStep.value = GateStep.Saving
        scope.launch {
            when (repository.answerGate(page.isMember, acceptance)) {
                is DataResult.Failure -> currentGateStep.value = GateStep.Failed
                is DataResult.Success -> {
                    currentGateStep.value = GateStep.Asking
                    loader.change { it.copy(gate = null) }
                }
            }
        }
    }
}

/** Keeps a story's page while the phone turns. */
class StoryScreenViewModel(backend: GhemotocBackend, storySlug: String, appLanguage: String) : ViewModel() {
    /** The page. */
    val story = StoryPageLoader(
        scope = viewModelScope,
        signInState = backend.session.signInState,
        repository = StoryPageRepository(
            backend.calls,
            VisitAnswers.current,
            genres = { (backend.genres.all() as? DataResult.Success)?.value.orEmpty() },
            moods = { (backend.moods.all() as? DataResult.Success)?.value.orEmpty() },
            languages = backend.openingLanguages,
            appLanguage = appLanguage,
        ),
        storySlug = storySlug,
        onFollowed = backend.phoneNotifications::followed,
    )
}
