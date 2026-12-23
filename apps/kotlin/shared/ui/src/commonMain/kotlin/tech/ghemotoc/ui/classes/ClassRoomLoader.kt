/*
 * What a class's page has beside its threads: the contest, the points, the shared stories, the
 * homework and the winner's window (S1-E16-25; boards G03 and G07).
 * Who calls it: ClassParts, through ClassViewModel.
 * What it calls next: ClassRepository. ClassLoaderTest covers it.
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
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/**
 * The class.
 *
 * @property points null while class points are off.
 * @property dueDays when a thread is due, by the thread's number.
 * @property isPartMissing true when a part didn't load; the rest of the page still shows.
 */
data class ClassPage(
    val contests: ContestsAnswer? = null,
    val points: PointsSummary? = null,
    val storyCount: Int? = null,
    val dueDays: Map<Long, String> = emptyMap(),
    val winner: WinnerNotice? = null,
    val isPartMissing: Boolean = false,
)

/** What the pupil is doing with the contest. */
data class ContestActing(val isSaving: Boolean = false, val problem: ClassProblem? = null)

/** One class. @param slug its space's address. */
class ClassRoomLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val classes: ClassRepository,
    private val slug: String,
) {
    private val currentActing = MutableStateFlow(ContestActing())

    /** What the pupil is doing with the contest. */
    val acting: StateFlow<ContestActing> = currentActing.asStateFlow()

    /** The class's parts. */
    val page = PageLoader(scope, signInState) { isMember -> read(isMember) }

    /** The parts side by side; one that fails leaves the others on the page. */
    private suspend fun read(isMember: Boolean): DataResult<ClassPage> = coroutineScope {
        // Only members of a class see any of it, and they are signed in.
        if (!isMember) return@coroutineScope DataResult.Success(ClassPage())
        val contests = async { classes.contests(slug) }
        val points = async { classes.points(slug) }
        val stories = async { classes.stories(slug) }
        val homework = async { classes.homework(slug) }
        val winner = async { classes.winnerNotice(slug) }
        val answers = listOf(contests.await(), points.await(), stories.await(), homework.await(), winner.await())
        DataResult.Success(
            ClassPage(
                contests = contests.await().valueOrNull(),
                points = points.await().valueOrNull()?.takeIf { it.enabled },
                storyCount = stories.await().valueOrNull()?.size,
                dueDays = homework.await().valueOrNull().orEmpty().mapNotNull { due -> due.dueAt?.let { due.number to it } }.toMap(),
                winner = winner.await().valueOrNull(),
                isPartMissing = answers.any { it is DataResult.Failure },
            ),
        )
    }

    /** Enters the contest. */
    fun enter(contest: RunningContest) = save { classes.enterContest(contest.id) }

    /** Steps out of the contest. */
    fun stepOut(contest: RunningContest) = save { classes.leaveContest(contest.id) }

    /** One change at a time; what the pupil may do next comes from the database again. */
    private fun save(change: suspend () -> DataResult<Unit>) {
        if (currentActing.value.isSaving) return
        currentActing.value = ContestActing(isSaving = true)
        scope.launch {
            val problem = (change() as? DataResult.Failure)?.let(::classProblemFor)
            currentActing.value = ContestActing(problem = problem)
            page.refreshQuietly()
        }
    }

    /** The winner closed their window. It goes at once; without an answer it comes back next time. */
    fun winnerSeen(notice: WinnerNotice) {
        page.change { it.copy(winner = null) }
        scope.launch { classes.winnerNoticeSeen(notice.contestId) }
    }
}

/** The answer, or null when it didn't come. */
private fun <T> DataResult<T>.valueOrNull(): T? = (this as? DataResult.Success)?.value

/** Keeps a class while a chapter is open on top or the phone turns. */
class ClassViewModel(backend: GhemotocBackend, slug: String) : ViewModel() {
    /** The class. */
    val room = ClassRoomLoader(viewModelScope, backend.session.signInState, ClassRepository(backend.calls), slug)
}
