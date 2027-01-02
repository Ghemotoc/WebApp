/*
 * Checks what Edit profile sends, asks and says (APPS-ME-1; board J01).
 * Who calls it: Gradle (:androidApp:testDebugUnitTest).
 */
package tech.ghemotoc.android.settings

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.LONGEST_HEADLINE
import tech.ghemotoc.data.MemberSettingsRepository
import tech.ghemotoc.data.MyProfileRepository
import tech.ghemotoc.data.NameOutcome
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.settings.EditProfileModel

class EditProfileModelTest {
    private val account = FakeAccount()
    private val model = EditProfileModel(
        CoroutineScope(Job() + Dispatchers.Unconfined),
        MutableStateFlow(SignInState.SignedIn),
        MyProfileRepository(account, account),
        MemberSettingsRepository(account, account),
    )

    @Test
    fun savingWithNothingChangedClosesThePageAndSendsNothing() {
        model.save()
        assertTrue(model.state.value.isClosed)
        assertEquals(emptyList(), account.sent)
    }

    @Test
    fun onlyTheChangedFieldsAreSentAndNamesGoLast() {
        model.type { it.copy(handle = "lia", penName = "Lia Salt", bio = " Writes at night. ") }
        model.save()
        assertEquals(
            listOf("set_my_bio Writes at night.", "set_my_pen_name Lia Salt", "set_my_handle lia"),
            account.sent,
        )
        assertTrue(model.state.value.isClosed)
    }

    @Test
    fun aHeadlineThatIsTooLongIsNotSent() {
        model.type { it.copy(headline = "a".repeat(LONGEST_HEADLINE + 1)) }
        model.save()
        assertTrue(model.state.value.problems.isHeadlineTooLong)
        assertEquals(emptyList(), account.sent)
    }

    @Test
    fun aPhoneNumberInTheBioIsAskedAboutFirst() {
        model.type { it.copy(bio = "Call 0722 123 456") }
        model.save()
        assertTrue(model.state.value.isAsking)
        assertEquals(emptyList(), account.sent)
        model.saveAnyway()
        assertEquals(listOf("set_my_bio Call 0722 123 456"), account.sent)
    }

    @Test
    fun aMemberWhoTurnedTheCheckOffIsNotAsked() {
        account.answers["my_privacy_settings"] = """{"is_under_18":false,"checks_personal_details":false}"""
        model.loader.tryAgain()
        model.type { it.copy(bio = "Call 0722 123 456") }
        model.save()
        assertFalse(model.state.value.isAsking)
    }

    @Test
    fun aTakenUsernameStaysOnThePageAndThePenNameIsNotSentTwice() {
        account.answers["set_my_handle"] = "\"taken\""
        model.type { it.copy(handle = "inkwolf", penName = "Ink") }
        model.save()
        assertEquals(NameOutcome.Taken, model.state.value.problems.handle)
        assertFalse(model.state.value.isClosed)
        account.sent.clear()
        account.answers["set_my_handle"] = "\"ok\""
        model.type { it.copy(handle = "lia") }
        model.save()
        assertEquals(listOf("set_my_handle lia"), account.sent)
    }

    @Test
    fun aRefusedWebsiteIsSaidBesideItsField() {
        account.failures["set_my_headline_and_website"] = DataResult.Failure(DataProblem.Refused)
        model.type { it.copy(website = "nowhere") }
        model.save()
        assertTrue(model.state.value.problems.isWebsiteWrong)
    }

    @Test
    fun whatWasTypedStaysAfterAFailure() {
        account.failures["set_my_bio"] = DataResult.Failure(DataProblem.Offline)
        model.type { it.copy(bio = "New words", penName = "New name") }
        model.save()
        assertTrue(model.state.value.problems.hasFailed)
        assertEquals("New words", model.state.value.typed?.bio)
        // The names wait: they change once every 30 days, so they go only with the rest.
        assertEquals(listOf("set_my_bio New words"), account.sent)
    }

    @Test
    fun aSecondPressWhileSavingSendsNothingTwice() {
        model.type { it.copy(bio = "New words") }
        val gate = CompletableDeferred<Unit>()
        account.gate = gate
        model.save()
        model.save()
        gate.complete(Unit)
        assertEquals(listOf("set_my_bio New words"), account.sent)
    }
}
