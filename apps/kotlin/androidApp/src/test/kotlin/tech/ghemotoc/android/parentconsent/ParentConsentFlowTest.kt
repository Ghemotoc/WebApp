/* Asking a parent: which page shows and what is sent (S1-E16-21; board H11). */
package tech.ghemotoc.android.parentconsent

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import tech.ghemotoc.core.api.ConsentFailure
import tech.ghemotoc.core.api.ConsentRequest
import tech.ghemotoc.data.ConsentStatus
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ParentConsent
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.parentconsent.ParentConsentFlow
import tech.ghemotoc.ui.parentconsent.ParentStep
import tech.ghemotoc.ui.parentconsent.parentStepFor

private const val PARENT = "parent@example.com"

class ParentConsentFlowTest {
    private val notAsked = ParentConsent(outcome = "ok", needsConsent = true)
    private val waiting = notAsked.copy(status = ConsentStatus.Waiting, parentEmail = PARENT, language = "ro")
    private var consent = notAsked
    private var failure: ConsentFailure.Error? = null
    private val sent = mutableListOf<ConsentRequest>()

    private val flow = ParentConsentFlow(
        scope = CoroutineScope(Dispatchers.Unconfined),
        read = { DataResult.Success(consent) },
        ask = {
            sent += it
            if (failure == null) consent = waiting
            failure
        },
        language = ConsentRequest.Language.EN,
    ).apply { load() }

    @Test
    fun `each answer of the database has a page of its own`() {
        assertEquals(ParentStep.Ask, parentStepFor(notAsked))
        assertEquals(ParentStep.Sent, parentStepFor(waiting))
        assertEquals(ParentStep.Withdrawn, parentStepFor(notAsked.copy(status = ConsentStatus.Withdrawn)))
        assertEquals(ParentStep.Ask, parentStepFor(notAsked.copy(status = ConsentStatus.Refused)))
        assertEquals(ParentStep.Agreed, parentStepFor(ParentConsent("ok", status = ConsentStatus.Agreed)))
        assertEquals(ParentStep.NothingToDo, parentStepFor(ParentConsent("ok")))
        assertEquals(ParentStep.NothingToDo, parentStepFor(ParentConsent("signed_out", needsConsent = true)))
    }

    @Test
    fun `the email goes out in the picked language, and the page says so`() {
        flow.changeEmail(" $PARENT ")
        flow.pickLanguage(ConsentRequest.Language.RO)
        flow.send()
        assertEquals(listOf(ConsentRequest(PARENT, ConsentRequest.Language.RO)), sent)
        assertEquals(ScreenState.Ready(waiting), flow.state.value.consent)
        assertFalse(flow.state.value.wasSentAgain)
    }

    @Test
    fun `an address that can't be right is not sent, and what was typed stays`() {
        flow.changeEmail("parent")
        flow.send()
        assertEquals(ConsentFailure.Error.INVALID, flow.state.value.failure)
        assertEquals("parent", flow.state.value.email)
        assertTrue(sent.isEmpty())
    }

    @Test
    fun `a refused email says why and keeps the address`() {
        failure = ConsentFailure.Error.UNAVAILABLE
        flow.changeEmail(PARENT)
        flow.send()
        assertEquals(ConsentFailure.Error.UNAVAILABLE, flow.state.value.failure)
        assertEquals(PARENT, flow.state.value.email)
        assertFalse(flow.state.value.isBusy)
    }

    @Test
    fun `sending again uses the same address and language`() {
        flow.sendAgain(waiting)
        assertEquals(listOf(ConsentRequest(PARENT, ConsentRequest.Language.RO)), sent)
        assertTrue(flow.state.value.wasSentAgain)
    }

    @Test
    fun `the parent's address never reaches a log`() {
        flow.changeEmail(PARENT)
        assertFalse(PARENT in flow.state.value.toString() + waiting.toString())
    }
}
