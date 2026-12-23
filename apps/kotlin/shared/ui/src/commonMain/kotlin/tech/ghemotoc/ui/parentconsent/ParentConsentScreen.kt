/*
 * "Ask a parent or guardian", for members whose country asks for a parent's yes (S1-E16-21;
 * board H11; the website's ParentConsentPage).
 * Who calls it: RouteScreen, for AppRoute.AskParent: from Home and the Write tab. Home's card
 * uses the words for the deadline and for a failure.
 * What it calls next: ParentConsentViewModel. The parent answers on the website, from the email.
 */
package tech.ghemotoc.ui.parentconsent

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ConsentFailure
import tech.ghemotoc.core.api.ConsentRequest
import tech.ghemotoc.data.ParentConsent
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MessagePage
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.components.onOwnLine
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__parentConsent__notice__action
import tech.ghemotoc.ui.resources.account__parentConsent__notice__withdrawnBody
import tech.ghemotoc.ui.resources.account__parentConsent__withdrawnHeading
import tech.ghemotoc.ui.resources.parentConsent__agreedBody
import tech.ghemotoc.ui.resources.parentConsent__agreedHeading
import tech.ghemotoc.ui.resources.parentConsent__changeEmail
import tech.ghemotoc.ui.resources.parentConsent__deadline
import tech.ghemotoc.ui.resources.parentConsent__emailLabel
import tech.ghemotoc.ui.resources.parentConsent__failures__already_answered
import tech.ghemotoc.ui.resources.parentConsent__failures__gone
import tech.ghemotoc.ui.resources.parentConsent__failures__invalid
import tech.ghemotoc.ui.resources.parentConsent__failures__not_needed
import tech.ghemotoc.ui.resources.parentConsent__failures__own_email
import tech.ghemotoc.ui.resources.parentConsent__failures__signed_out
import tech.ghemotoc.ui.resources.parentConsent__failures__too_soon
import tech.ghemotoc.ui.resources.parentConsent__failures__unavailable
import tech.ghemotoc.ui.resources.parentConsent__heading
import tech.ghemotoc.ui.resources.parentConsent__intro
import tech.ghemotoc.ui.resources.parentConsent__languageLabel
import tech.ghemotoc.ui.resources.parentConsent__languages__en
import tech.ghemotoc.ui.resources.parentConsent__languages__ro
import tech.ghemotoc.ui.resources.parentConsent__meanwhile
import tech.ghemotoc.ui.resources.parentConsent__nothingToDo
import tech.ghemotoc.ui.resources.parentConsent__opensAfter
import tech.ghemotoc.ui.resources.parentConsent__readStories
import tech.ghemotoc.ui.resources.parentConsent__send
import tech.ghemotoc.ui.resources.parentConsent__sendAgain
import tech.ghemotoc.ui.resources.parentConsent__sending
import tech.ghemotoc.ui.resources.parentConsent__sentAgain
import tech.ghemotoc.ui.resources.parentConsent__sentBody
import tech.ghemotoc.ui.resources.parentConsent__sentHeading
import tech.ghemotoc.ui.signin.BusyButton
import tech.ghemotoc.ui.signin.EmailField
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.story.interfaceLanguage

/** The screen. @param modifier size and padding from the frame. */
@Composable
fun ParentConsentScreen(modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val flow = viewModel(key = "ask-parent") { ParentConsentViewModel(backend, language) }.flow
    val state by flow.state.collectAsStateWithLifecycle()
    // The parent may have answered while the app was away.
    LifecycleResumeEffect(flow) {
        flow.load()
        onPauseOrDispose { }
    }
    when (val consent = state.consent) {
        ScreenState.Loading, ScreenState.Empty -> FormPage(stringResource(Res.string.parentConsent__heading), modifier) {}
        is ScreenState.Problem -> FormPage(stringResource(Res.string.parentConsent__heading), modifier) {
            CouldNotLoad(consent.problem, rememberFailedTries(consent), flow::tryAgain)
        }
        is ScreenState.Ready -> StepPage(consent.value, state, flow, modifier)
    }
}

/** The page for where the request stands. */
@Composable
private fun StepPage(consent: ParentConsent, state: ParentConsentState, flow: ParentConsentFlow, modifier: Modifier) {
    val leave = LocalAppNavigator.current::back
    when (parentStepFor(consent)) {
        ParentStep.Ask -> AskParentPage(consent, state, flow, modifier, onBack = null)
        ParentStep.Sent -> when {
            state.isChangingEmail -> AskParentPage(consent, state, flow, modifier, onBack = flow::closeForm)
            else -> SentPage(consent, state, flow, modifier)
        }
        ParentStep.Withdrawn -> when {
            state.isChangingEmail -> AskParentPage(consent, state, flow, modifier, onBack = flow::closeForm)
            else -> WithdrawnPage(flow, modifier)
        }
        ParentStep.Agreed -> MessagePage(
            stringResource(Res.string.parentConsent__agreedHeading),
            modifier,
            stringResource(Res.string.parentConsent__agreedBody, dayIn(consent.decidedAt)),
        ) { ReadStoriesButton(leave) }
        ParentStep.NothingToDo -> MessagePage(stringResource(Res.string.parentConsent__nothingToDo), modifier) { ReadStoriesButton(leave) }
    }
}

/** The parent's email address and the language to write in (board H11). */
@Composable
private fun AskParentPage(
    consent: ParentConsent,
    state: ParentConsentState,
    flow: ParentConsentFlow,
    modifier: Modifier,
    onBack: (() -> Unit)?,
) = FormPage(
    stringResource(Res.string.parentConsent__heading),
    modifier,
    line = stringResource(Res.string.parentConsent__intro),
    onBack = onBack,
) {
    val isAboutAddress = state.failure == ConsentFailure.Error.INVALID || state.failure == ConsentFailure.Error.OWN_EMAIL
    EmailField(
        stringResource(Res.string.parentConsent__emailLabel),
        state.email,
        flow::changeEmail,
        // The parent's address, never the member's own; the phone may offer one it knows.
        ContentType.EmailAddress,
        problem = if (isAboutAddress) failureWords(state.failure) else null,
        onDone = flow::send,
    )
    PickRow(stringResource(Res.string.parentConsent__languageLabel), emailLanguages(), state.language, flow::pickLanguage)
    if (!isAboutAddress) failureWords(state.failure)?.let { ProblemLine(it) }
    BusyButton(Res.string.parentConsent__send, Res.string.parentConsent__sending, state.isBusy, flow::send)
    PageText("${stringResource(Res.string.parentConsent__meanwhile)} ${stringResource(Res.string.parentConsent__opensAfter)}")
    deadlineWords(consent)?.let { PageText(it) }
}

/** The email is on its way; the member can send it once more or to someone else. */
@Composable
private fun SentPage(consent: ParentConsent, state: ParentConsentState, flow: ParentConsentFlow, modifier: Modifier) {
    val address = consent.parentEmail.orEmpty()
    val sentTo = onOwnLine(address, stringResource(Res.string.parentConsent__sentBody, address))
    MessagePage(
        stringResource(Res.string.parentConsent__sentHeading),
        modifier,
        "$sentTo ${stringResource(Res.string.parentConsent__opensAfter)}",
        note = deadlineWords(consent),
    ) {
        failureWords(state.failure)?.let { ProblemLine(it) }
        if (state.wasSentAgain) SmallLine(stringResource(Res.string.parentConsent__sentAgain))
        ButtonGroup { QuietButton(stringResource(Res.string.parentConsent__sendAgain), { flow.sendAgain(consent) }, isResting = state.isBusy) }
        LinkButton(stringResource(Res.string.parentConsent__changeEmail), flow::openForm, isResting = state.isBusy)
    }
}

/** The parent took the yes back: what still works, and the way to ask again. */
@Composable
private fun WithdrawnPage(flow: ParentConsentFlow, modifier: Modifier) = MessagePage(
    stringResource(Res.string.account__parentConsent__withdrawnHeading),
    modifier,
    stringResource(Res.string.account__parentConsent__notice__withdrawnBody),
) { ButtonGroup { MainButton(stringResource(Res.string.account__parentConsent__notice__action), flow::openForm) } }

/** The way out of a page with nothing left to do. */
@Composable
private fun ReadStoriesButton(onLeave: () -> Unit) =
    ButtonGroup { MainButton(stringResource(Res.string.parentConsent__readStories), onLeave) }

/** The two languages of the email, each in its own words. */
@Composable
private fun emailLanguages(): List<PickChoice<ConsentRequest.Language>> = listOf(
    PickChoice(ConsentRequest.Language.EN, stringResource(Res.string.parentConsent__languages__en)),
    PickChoice(ConsentRequest.Language.RO, stringResource(Res.string.parentConsent__languages__ro)),
)

/** "No yes by 6 January 2027? The account and its data are deleted.", or null without a date. */
@Composable
internal fun deadlineWords(consent: ParentConsent): String? {
    val deadline = consent.deadline?.let { Instant.parseOrNull(it) } ?: return null
    return stringResource(Res.string.parentConsent__deadline, longDate(deadline))
}

/** The day of [moment] in words, or blank when it isn't known. */
@Composable
private fun dayIn(moment: String?): String = moment?.let { Instant.parseOrNull(it) }?.let { longDate(it) }.orEmpty()

/** Why the email wasn't sent. */
@Composable
internal fun failureWords(failure: ConsentFailure.Error?): String? = when (failure) {
    null -> null
    ConsentFailure.Error.SIGNED_OUT -> stringResource(Res.string.parentConsent__failures__signed_out)
    ConsentFailure.Error.INVALID -> stringResource(Res.string.parentConsent__failures__invalid)
    ConsentFailure.Error.OWN_EMAIL -> stringResource(Res.string.parentConsent__failures__own_email)
    ConsentFailure.Error.TOO_SOON -> stringResource(Res.string.parentConsent__failures__too_soon)
    ConsentFailure.Error.NOT_NEEDED -> stringResource(Res.string.parentConsent__failures__not_needed)
    ConsentFailure.Error.GONE -> stringResource(Res.string.parentConsent__failures__gone)
    ConsentFailure.Error.ALREADY_ANSWERED -> stringResource(Res.string.parentConsent__failures__already_answered)
    ConsentFailure.Error.UNAVAILABLE -> stringResource(Res.string.parentConsent__failures__unavailable)
}
