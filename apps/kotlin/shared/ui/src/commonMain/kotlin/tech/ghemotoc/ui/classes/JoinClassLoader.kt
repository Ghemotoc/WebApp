/*
 * Looks a class code up and joins with it (S1-E16-25; boards G01 and G02).
 * Who calls it: JoinClassScreen, through JoinClassViewModel.
 * What it calls next: ClassRepository. JoinClassLoaderTest covers it.
 */
package tech.ghemotoc.ui.classes

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState

/** Why no class came for a code. */
enum class CodeProblem { Empty, Unknown, Ended, NotLoaded }

/**
 * What the page shows.
 *
 * @property invite the class behind the code, once it was found.
 * @property joined after joining; the class opens when its pupil may read it.
 */
data class JoiningClass(
    val isBusy: Boolean = false,
    val codeProblem: CodeProblem? = null,
    val invite: InvitedClass? = null,
    val joinProblem: ClassProblem? = null,
    val joined: JoinedClass? = null,
)

/** One code. @param scope runs the calls; cancelling it stops them. */
class JoinClassLoader(private val scope: CoroutineScope, private val classes: ClassRepository) {
    private val currentState = MutableStateFlow(JoiningClass())
    private var code = ""

    /** What the page shows. */
    val state: StateFlow<JoiningClass> = currentState.asStateFlow()

    /** Finds the class behind [typed]. */
    fun find(typed: String) {
        if (currentState.value.isBusy) return
        code = tidyCode(typed)
        if (code.isEmpty()) {
            currentState.value = JoiningClass(codeProblem = CodeProblem.Empty)
            return
        }
        currentState.value = JoiningClass(isBusy = true)
        scope.launch {
            currentState.value = when (val answer = classes.invite(code)) {
                is DataResult.Failure -> JoiningClass(codeProblem = CodeProblem.NotLoaded)
                is DataResult.Success -> found(answer.value)
            }
        }
    }

    private fun found(answer: InviteAnswer): JoiningClass = when {
        answer.isValid -> JoiningClass(invite = answer.space)
        answer.hasEnded -> JoiningClass(codeProblem = CodeProblem.Ended)
        else -> JoiningClass(codeProblem = CodeProblem.Unknown)
    }

    /** Typing again takes the last problem away. */
    fun typing() = currentState.update { it.copy(codeProblem = null) }

    /** Not now: back to the field. */
    fun notNow() {
        currentState.value = JoiningClass()
    }

    /** Joins the class that was found. */
    fun join() {
        if (currentState.value.isBusy) return
        currentState.update { it.copy(isBusy = true, joinProblem = null) }
        scope.launch {
            when (val answer = classes.join(code)) {
                is DataResult.Failure -> currentState.update { it.copy(isBusy = false, joinProblem = classProblemFor(answer)) }
                is DataResult.Success -> currentState.update { it.copy(isBusy = false, joined = answer.value) }
            }
        }
    }
}

/** Keeps the code's class while the phone turns or Log in is open on top. @param code from a link, or null. */
class JoinClassViewModel(backend: GhemotocBackend, code: String?) : ViewModel() {
    /** The code. */
    val joining = JoinClassLoader(viewModelScope, ClassRepository(backend.calls))

    /** Whether somebody is signed in: a visitor sees the class's name, and joins with an account. */
    val signIn: Flow<SignInState> = backend.session.signInState

    init {
        if (code != null) joining.find(code)
    }
}
