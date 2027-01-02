/*
 * Keeps Log in and Join free while the phone turns (APPS-3f).
 * Who calls it: SignInScreen, one per opened screen.
 * What it calls next: LogInFlow, JoinFlow and CompanySignInFlow, which hold the rules.
 *
 * What was typed lives in memory only: a password is never written to the phone's saved state.
 */
package tech.ghemotoc.ui.signin

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.platform.isApplePhone
import kotlin.time.Clock

/** The three pages of one screen, so finishing any of them closes just one screen. */
enum class SignInPage { LogIn, Join, Finish }

/**
 * Holds the open [page] and its flow.
 *
 * @param language the app's language.
 * @param firstPage the page the screen was opened on.
 */
class SignInViewModel(
    private val backend: GhemotocBackend,
    private val language: String,
    firstPage: SignInPage,
) : ViewModel() {
    private val currentPage = MutableStateFlow(firstPage)
    private val currentlyDone = MutableStateFlow(false)

    /** The page on screen. */
    val page: StateFlow<SignInPage> = currentPage.asStateFlow()

    /** True once the screen has nothing left to do and can close. */
    val isDone: StateFlow<Boolean> = currentlyDone.asStateFlow()

    /** Log in. */
    val logIn = LogInFlow(
        scope = viewModelScope,
        signIn = backend.signIn,
        now = { Clock.System.now() },
        onSignedIn = { currentlyDone.value = true },
        onNeedsToJoin = { currentPage.value = SignInPage.Finish },
    )

    /** Continue with Google or Apple, on Log in and Join free alike (APPS-SOCIAL-1). */
    val company = CompanySignInFlow(
        scope = viewModelScope,
        signIn = backend.signIn,
        readCompanies = { companiesToShow(backend.signInCompanies.switchedOn(), isApplePhone) },
        onSignedIn = { currentlyDone.value = true },
        onNeedsToJoin = { currentPage.value = SignInPage.Finish },
    )

    /** Join free; made when first opened, because it reads the rules straight away. */
    val join: JoinFlow by lazy { joinFlow(isFinishing = false) }

    /** Almost there. */
    val finish: JoinFlow by lazy { joinFlow(isFinishing = true) }

    /** "Already a member? Log in"; after joining, with the address the link went to. */
    fun openLogIn() {
        (join.state.value.step as? JoinStep.EmailSent)?.let { logIn.startWith(it.email) }
        currentPage.value = SignInPage.LogIn
    }

    /** "New here? Join free". */
    fun openJoin() {
        currentPage.value = SignInPage.Join
    }

    /** One of the two ways of joining. */
    private fun joinFlow(isFinishing: Boolean) = JoinFlow(
        scope = viewModelScope,
        signUp = backend.signUp,
        readRules = { backend.joinRules.read(language) },
        language = language,
        now = { Clock.System.now() },
        isFinishing = isFinishing,
        waitingLink = backend.waitingLink,
        onFinished = { currentlyDone.value = true },
    )
}
