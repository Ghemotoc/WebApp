/* What Continue with Google and Apple do with each answer (APPS-SOCIAL-1; board H05). */
package tech.ghemotoc.android.signin

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import tech.ghemotoc.data.COMPANY_RETURN_ADDRESS
import tech.ghemotoc.data.SignInCompany
import tech.ghemotoc.data.SignInRepository
import tech.ghemotoc.ui.signin.CompanyMessage
import tech.ghemotoc.ui.signin.CompanySignInFlow
import tech.ghemotoc.ui.signin.CompanySignInState
import tech.ghemotoc.ui.signin.companiesToShow
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class CompanySignInFlowTest {
    private val auth = FakeAuth()
    private val database = FakeDatabase("my_app_access" to "\"member\"")
    private var ended = ""
    private val flow = CompanySignInFlow(
        scope = CoroutineScope(Dispatchers.Unconfined),
        signIn = SignInRepository(auth, database),
        readCompanies = { SignInCompany.entries },
        onSignedIn = { ended = "signed in" },
        onNeedsToJoin = { ended = "needs to join" },
    )

    private val shown: CompanySignInState get() = flow.state.value

    /** Presses Google and gets as far as its page. */
    private fun goToGoogle() {
        flow.open(SignInCompany.Google)
        flow.pageOpened()
    }

    @Test
    fun aMemberComesBackSignedIn() {
        flow.open(SignInCompany.Google)
        assertEquals("https://example.com/Google", shown.pageToOpen)
        assertTrue(shown.isBusy)
        flow.pageOpened()
        assertNull(shown.pageToOpen)
        flow.pageClosed("$COMPANY_RETURN_ADDRESS?code=abc")
        assertEquals("signed in", ended)
        assertEquals(listOf("page Google", "company code abc"), auth.made)
        assertFalse(shown.isBusy)
    }

    @Test
    fun aNewAccountGoesOnToItsUsernameAndDateOfBirth() {
        database.answers["my_app_access"] = "\"not_joined\""
        goToGoogle()
        flow.pageClosed("$COMPANY_RETURN_ADDRESS?code=abc")
        assertEquals("needs to join", ended)
    }

    @Test
    fun closingThePageSaysNothingAndTheButtonsWorkAgain() {
        goToGoogle()
        flow.pageClosed(null)
        assertNull(shown.message)
        assertFalse(shown.isBusy)
        flow.open(SignInCompany.Apple)
        assertEquals("https://example.com/Apple", shown.pageToOpen)
    }

    @Test
    fun comingBackFromSomewhereElseChangesNothing() {
        flow.open(SignInCompany.Google)
        flow.pageClosed(null)
        assertEquals("https://example.com/Google", shown.pageToOpen)
        assertTrue(shown.isBusy)
    }

    @Test
    fun theAnswerStillCountsWhenThePhoneClosedTheAppMeanwhile() {
        flow.pageClosed("$COMPANY_RETURN_ADDRESS?code=abc")
        assertEquals("signed in", ended)
    }

    @Test
    fun aSecondPressWhileTheFirstIsOnItsWayDoesNothing() {
        flow.open(SignInCompany.Google)
        flow.open(SignInCompany.Apple)
        assertEquals(listOf("page Google"), auth.made)
    }

    @Test
    fun eachProblemHasItsOwnWords() {
        goToGoogle()
        flow.pageClosed("$COMPANY_RETURN_ADDRESS?error=x&error_description=identity_link_not_requested")
        assertEquals(CompanyMessage.HasAccount, shown.message)
        goToGoogle()
        assertNull(shown.message)
        flow.pageFailed()
        assertEquals(CompanyMessage.Failed, shown.message)
        assertFalse(shown.isBusy)
        auth.answer = refusedWith("user_banned")
        goToGoogle()
        flow.pageClosed("$COMPANY_RETURN_ADDRESS?code=abc")
        assertEquals(CompanyMessage.Banned, shown.message)
        assertEquals("", ended)
    }

    @Test
    fun anIphoneShowsGoogleOnlyBesideApple() {
        val google = listOf(SignInCompany.Google)
        assertEquals(emptyList(), companiesToShow(google, isApplePhone = true))
        assertEquals(google, companiesToShow(google, isApplePhone = false))
        assertEquals(listOf(SignInCompany.Apple, SignInCompany.Google), companiesToShow(SignInCompany.entries, isApplePhone = true))
    }
}
