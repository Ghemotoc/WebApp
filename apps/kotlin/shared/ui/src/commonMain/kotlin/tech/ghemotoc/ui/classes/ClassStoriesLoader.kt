/*
 * The stories a class shares, sharing one more and making one's own public again (S1-E16-25;
 * board G04).
 * Who calls it: ClassStoriesScreen, through ClassStoriesViewModel.
 * What it calls next: ClassRepository, SpaceRepository for the class's name and MyProfileRepository
 * for the member's own stories. ClassLoaderTest covers it.
 */
package tech.ghemotoc.ui.classes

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
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MyProfileRepository
import tech.ghemotoc.data.ProfileStory
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.spaces.SpaceRepository
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.stories.StoryCardAnswer

/**
 * The page.
 *
 * @property myHandle whose own stories can be made public again; nobody else's can, a teacher's
 *   wish included (user story S1-E8-11).
 * @property canShare false for a class that is closed, or for its teacher.
 * @property hasOwnStory false when nobody has shared yet and the member has no published story to
 *   share either, so that the page offers a new one. It is only looked up for that empty page.
 */
data class ClassStoriesPage(
    val className: String,
    val stories: List<StoryCardAnswer>,
    val myHandle: String?,
    val canShare: Boolean,
    val hasOwnStory: Boolean = true,
)

/** What the member is doing. @property done counts up after each change, so that its window closes. */
data class SharingStory(val isSaving: Boolean = false, val problem: ClassProblem? = null, val done: Int = 0)

/** The shared stories of one class. */
class ClassStoriesLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val classes: ClassRepository,
    private val spaces: SpaceRepository,
    private val profile: MyProfileRepository,
    private val slug: String,
) {
    private val currentSharing = MutableStateFlow(SharingStory())
    private val currentChoices = MutableStateFlow<ScreenState<List<ProfileStory>>>(ScreenState.Loading)

    /** What the member is doing. */
    val sharing: StateFlow<SharingStory> = currentSharing.asStateFlow()

    /** Their published stories, once they press Share a story. */
    val choices: StateFlow<ScreenState<List<ProfileStory>>> = currentChoices.asStateFlow()

    /** The class's stories. */
    val page = PageLoader(scope, signInState) { isMember -> read(isMember) }

    private suspend fun read(isMember: Boolean): DataResult<ClassStoriesPage> = coroutineScope {
        if (!isMember) return@coroutineScope DataResult.Failure(DataProblem.SignedOut)
        val space = async { spaces.space(slug) }
        val own = async { profile.own() }
        when (val stories = classes.stories(slug)) {
            is DataResult.Failure -> stories
            is DataResult.Success -> space.await().map { found ->
                val handle = (own.await() as? DataResult.Success)?.value?.handle
                val canShare = found.viewer.isIn && !found.viewer.isOwner && !found.isLocked
                val hasOwnStory = stories.value.isNotEmpty() || !canShare || hasPublishedStory()
                ClassStoriesPage(found.name, stories.value, handle, canShare, hasOwnStory)
            }
        }
    }

    /** True as well when it can't be known: Share a story then says what went wrong. */
    private suspend fun hasPublishedStory(): Boolean = when (val own = profile.page()) {
        is DataResult.Failure -> true
        is DataResult.Success -> own.value.stories.isNotEmpty()
    }

    /** Reads the member's stories for the window; the ones the class has already are left out. */
    fun loadChoices() {
        currentChoices.value = ScreenState.Loading
        scope.launch {
            currentChoices.value = when (val answer = profile.page()) {
                is DataResult.Failure -> ScreenState.Problem(answer.problem)
                is DataResult.Success -> {
                    val shared = page.page?.stories.orEmpty().map { it.slug }.toSet()
                    ScreenState.Ready(answer.value.stories.filterNot { it.slug in shared })
                }
            }
        }
    }

    /** Only the class reads the story from now on. */
    fun share(storySlug: String) = save(storySlug, slug)

    /** Everyone may read the story again. */
    fun makePublic(storySlug: String) = save(storySlug, classSlug = null)

    /** The window was closed, so its problem goes too. */
    fun forgetProblem() = currentSharing.update { it.copy(problem = null) }

    private fun save(storySlug: String, classSlug: String?) {
        if (currentSharing.value.isSaving) return
        currentSharing.update { it.copy(isSaving = true, problem = null) }
        scope.launch {
            when (val answer = classes.shareStory(storySlug, classSlug)) {
                is DataResult.Failure -> currentSharing.update { it.copy(isSaving = false, problem = classProblemFor(answer)) }
                is DataResult.Success -> {
                    currentSharing.update { it.copy(isSaving = false, done = it.done + 1) }
                    page.refreshQuietly()
                }
            }
        }
    }
}

/** Keeps the page while a story is open on top or the phone turns. */
class ClassStoriesViewModel(backend: GhemotocBackend, slug: String) : ViewModel() {
    /** The stories. */
    val stories = ClassStoriesLoader(
        viewModelScope,
        backend.session.signInState,
        ClassRepository(backend.calls),
        SpaceRepository(backend.calls),
        backend.myProfile,
        slug,
    )
}
