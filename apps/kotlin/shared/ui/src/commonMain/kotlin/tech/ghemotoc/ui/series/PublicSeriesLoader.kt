/*
 * Reads a series for its reader, and follows it (S1-E16-39; board B20; the website's
 * usePublicSeries and FollowButton).
 * Who calls it: PublicSeriesScreen, one per screen, so leaving it stops the calls.
 * What it calls next: public_series(), story_library_state() for each book, series_follow_state()
 * and follow_series(). They decide which books this reader may see.
 */
package tech.ghemotoc.ui.series

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.FollowSeriesRpc
import tech.ghemotoc.core.database.PublicSeriesRpc
import tech.ghemotoc.core.database.SeriesFollowStateRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.VisitAnswers

/** public_series() says so when the series is hidden, blocked or gone. */
private const val NOT_FOUND = "not_found"

/** follow_series() answers {"following": true}. */
@Serializable
private data class SeriesFollowAnswer(val following: Boolean)

/** Reads and follows one series. */
class PublicSeriesRepository(private val calls: DatabaseCalls) {
    private val stories = StoryPageRepository(calls, VisitAnswers.current)

    /**
     * The series with the reader's place in each book.
     *
     * @return the content, or the first problem: a page that lost the reader's place without saying
     *   so would send them back to the first book.
     */
    suspend fun page(seriesSlug: String, isMember: Boolean): DataResult<PublicSeriesContent> = coroutineScope {
        // Step 1: the series itself; a visitor has nothing more to read.
        val args = PublicSeriesRpc.Args(seriesSlug)
        val read = calls.call(PublicSeriesRpc.NAME, args, PublicSeriesRpc.Args.serializer(), PublicSeriesAnswer.serializer())
        val answer = when (read) {
            is DataResult.Failure -> return@coroutineScope read
            is DataResult.Success -> read.value
        }
        if (answer.outcome == NOT_FOUND) return@coroutineScope DataResult.Failure(DataProblem.NotFound)
        if (!isMember) {
            return@coroutineScope DataResult.Success(PublicSeriesContent(answer, isMember, answer.books.map { null }, isFollowing = null))
        }
        // Step 2: the member's part, side by side.
        val following = async { if (answer.isMine) null else isFollowing(seriesSlug) }
        val libraries = answer.books.map { book -> async { stories.library(book.slug) } }.awaitAll()
        val isFollowing = following.await()
        libraries.firstNotNullOfOrNull { it as? DataResult.Failure }?.let { return@coroutineScope it }
        val places = libraries.map { (it as DataResult.Success).value }
        DataResult.Success(PublicSeriesContent(answer, isMember, places, isFollowing))
    }

    private suspend fun isFollowing(seriesSlug: String): Boolean? {
        val args = SeriesFollowStateRpc.Args(seriesSlug)
        val answer = calls.call(SeriesFollowStateRpc.NAME, args, SeriesFollowStateRpc.Args.serializer(), Boolean.serializer().nullable)
        return (answer as? DataResult.Success)?.value
    }

    /** Follows the series, or stops following it; answers which it is now. */
    suspend fun setFollow(seriesSlug: String, shouldFollow: Boolean): DataResult<Boolean> = calls.call(
        FollowSeriesRpc.NAME,
        FollowSeriesRpc.Args(seriesSlug = seriesSlug, shouldFollow = shouldFollow),
        FollowSeriesRpc.Args.serializer(),
        SeriesFollowAnswer.serializer(),
    ).map { it.following }
}

/** Why a follow didn't change. */
enum class SeriesNotice { NotSaved, NotAllowed }

/** One series' page. @param scope runs the calls. @param onFollowed the reader now follows it. */
class PublicSeriesLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: PublicSeriesRepository,
    private val seriesSlug: String,
    private val onFollowed: () -> Unit = {},
) {
    /** The page's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> repository.page(seriesSlug, isMember) }

    private val currentNotice = MutableStateFlow<SeriesNotice?>(null)
    private var isSaving = false

    /** The line to show, or null. */
    val notice: StateFlow<SeriesNotice?> = currentNotice.asStateFlow()

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    /** Follows the series, or stops following it. A second tap waits for the first. */
    fun follow(shouldFollow: Boolean) {
        if (isSaving) return
        isSaving = true
        scope.launch {
            when (val answer = repository.setFollow(seriesSlug, shouldFollow)) {
                is DataResult.Success -> {
                    loader.change { it.copy(isFollowing = answer.value) }
                    if (shouldFollow) onFollowed()
                }
                is DataResult.Failure -> {
                    val isRefused = answer.problem == DataProblem.NotAllowed
                    currentNotice.value = if (isRefused) SeriesNotice.NotAllowed else SeriesNotice.NotSaved
                }
            }
            isSaving = false
        }
    }
}

/** Keeps the page while the phone turns. */
class PublicSeriesViewModel(backend: GhemotocBackend, seriesSlug: String) : ViewModel() {
    /** The page. */
    val series = PublicSeriesLoader(
        viewModelScope,
        backend.session.signInState,
        PublicSeriesRepository(backend.calls),
        seriesSlug,
        backend.phoneNotifications::followed,
    )
}
