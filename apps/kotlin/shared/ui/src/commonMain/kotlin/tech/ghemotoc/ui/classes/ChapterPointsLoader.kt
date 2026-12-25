/*
 * The points of one chapter in a class: giving, moving and reading them (S1-E16-25; boards G05
 * and G06).
 * Who calls it: ChapterPoints, through ChapterPointsViewModel.
 * What it calls next: ClassRepository. ChapterPointsLoaderTest covers it.
 */
package tech.ghemotoc.ui.classes

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend

/**
 * What the chapter's end shows.
 *
 * @property points null while they load, and for a chapter that isn't in a class.
 * @property problem why the last change wasn't saved.
 * @property saved counts up after each change, so that the window closes.
 */
data class ChapterPointsState(
    val points: ChapterPointsAnswer? = null,
    val isSaving: Boolean = false,
    val problem: ClassProblem? = null,
    val saved: Int = 0,
)

/**
 * The points of [chapterId].
 *
 * A chapter whose points don't load shows no button. The reader came to read, so nothing else on
 * the page changes, and opening the chapter again asks once more.
 */
class ChapterPointsLoader(private val scope: CoroutineScope, private val classes: ClassRepository, private val chapterId: String) {
    private val currentState = MutableStateFlow(ChapterPointsState())

    /** What the chapter's end shows. */
    val state: StateFlow<ChapterPointsState> = currentState.asStateFlow()

    init {
        scope.launch { read() }
    }

    private suspend fun read() {
        val answer = classes.chapterPoints(chapterId)
        if (answer is DataResult.Success) currentState.update { it.copy(points = answer.value) }
    }

    /** A classmate gives [points], or takes them back with none. */
    fun give(points: Int, note: String) = save { classes.givePoints(chapterId, points, note.takeIf { it.isNotBlank() }) }

    /** The teacher's points, or null to remove them. */
    fun setTeacher(points: Int?, note: String) = save { classes.setTeacherPoints(chapterId, points, note.takeIf { it.isNotBlank() }) }

    /** The window was closed, so its problem goes too. */
    fun forgetProblem() = currentState.update { it.copy(problem = null) }

    /** One change at a time; what is left afterwards comes from the database. */
    private fun save(change: suspend () -> DataResult<*>) {
        if (currentState.value.isSaving) return
        currentState.update { it.copy(isSaving = true, problem = null) }
        scope.launch {
            when (val answer = change()) {
                is DataResult.Failure -> currentState.update { it.copy(isSaving = false, problem = classProblemFor(answer)) }
                is DataResult.Success -> {
                    read()
                    currentState.update { it.copy(isSaving = false, saved = it.saved + 1) }
                }
            }
        }
    }
}

/** Keeps the points while the phone turns. */
class ChapterPointsViewModel(backend: GhemotocBackend, chapterId: String) : ViewModel() {
    /** The points. */
    val points = ChapterPointsLoader(viewModelScope, ClassRepository(backend.calls), chapterId)
}
