/*
 * What happens on Continue with Google and Continue with Apple, without any drawing
 * (APPS-SOCIAL-1; board H05).
 * Who calls it: SignInViewModel, one for Log in and Join free together, because the companies'
 * pages do both; CompanyButtons and CompanyPage through it.
 * What it calls next: SignInCompaniesRepository for the switches and SignInRepository for the rest.
 */
package tech.ghemotoc.ui.signin

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.SignInCompany
import tech.ghemotoc.data.SignInRepository
import tech.ghemotoc.data.SignInResult
import tech.ghemotoc.ui.platform.CompanyPageEvents
import tech.ghemotoc.ui.platform.isApplePhone

/** What the buttons have to say; CompanyButtons holds the words. */
enum class CompanyMessage { HasAccount, TooManyTries, Banned, WebsiteOnly, Failed }

/**
 * Everything the buttons show.
 * @property companies the buttons, in order; empty while none is switched on.
 * @property pageToOpen the company's page, until it is on screen.
 * @property isAway true while the person is on that page.
 * @property isBusy true from the press until the answer; the buttons rest meanwhile.
 */
data class CompanySignInState(
    val companies: List<SignInCompany> = emptyList(),
    val pageToOpen: String? = null,
    val isAway: Boolean = false,
    val isBusy: Boolean = false,
    val message: CompanyMessage? = null,
)

/**
 * The buttons to show of the companies [switchedOn]. On an iPhone or iPad, Google shows only
 * beside Apple: the App Store asks an app that offers another company's sign-in to offer one that
 * can hide the email address too (App Review Guidelines, 4.8). Apple's button stands first there.
 */
fun companiesToShow(switchedOn: List<SignInCompany>, isApplePhone: Boolean): List<SignInCompany> =
    when {
        !isApplePhone -> switchedOn
        SignInCompany.Apple !in switchedOn -> emptyList()
        else -> switchedOn.sortedByDescending { it == SignInCompany.Apple }
    }

/**
 * Runs the buttons.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param readCompanies the buttons to show.
 * @param onSignedIn a member is in: the screen can close.
 * @param onNeedsToJoin a new account: ask for its username and date of birth.
 */
class CompanySignInFlow(
    private val scope: CoroutineScope,
    private val signIn: SignInRepository,
    private val readCompanies: suspend () -> List<SignInCompany>,
    private val onSignedIn: () -> Unit,
    private val onNeedsToJoin: () -> Unit,
) : CompanyPageEvents {
    private val current = MutableStateFlow(CompanySignInState())

    /** What the buttons draw. */
    val state: StateFlow<CompanySignInState> = current.asStateFlow()

    init {
        scope.launch {
            val companies = readCompanies()
            current.update { it.copy(companies = companies) }
        }
    }

    /** One of the buttons. */
    fun open(company: SignInCompany) {
        if (current.value.isBusy) return
        current.update { it.copy(isBusy = true, message = null) }
        scope.launch {
            val page = signIn.companyPage(company)
            current.update { it.copy(pageToOpen = page) }
        }
    }

    override fun pageOpened() = current.update { it.copy(pageToOpen = null, isAway = true) }

    override fun pageFailed() = current.update {
        it.copy(pageToOpen = null, isBusy = false, message = CompanyMessage.Failed)
    }

    override fun pageClosed(returnAddress: String?) {
        // The screen also comes back from places that have nothing to do with this. An address
        // counts even then: the phone may have closed the app while the page was open.
        if (returnAddress == null && !current.value.isAway) return
        current.update { it.copy(isAway = false, isBusy = true, message = null) }
        scope.launch {
            try {
                show(signIn.withCompanyReturn(returnAddress))
            } finally {
                current.update { it.copy(isBusy = false) }
            }
        }
    }

    /** Shows how it went. */
    private fun show(result: SignInResult) {
        when (result) {
            SignInResult.SignedIn -> onSignedIn()
            SignInResult.NeedsToJoin -> onNeedsToJoin()
            // Closing the page was the person's own choice, so nothing is said.
            SignInResult.Cancelled -> Unit
            SignInResult.HasAccountAlready -> say(CompanyMessage.HasAccount)
            SignInResult.TooManyTries -> say(CompanyMessage.TooManyTries)
            SignInResult.Banned -> say(CompanyMessage.Banned)
            SignInResult.WebsiteOnly -> say(CompanyMessage.WebsiteOnly)
            else -> say(CompanyMessage.Failed)
        }
    }

    /** Shows one message. */
    private fun say(message: CompanyMessage) = current.update { it.copy(message = message) }
}
