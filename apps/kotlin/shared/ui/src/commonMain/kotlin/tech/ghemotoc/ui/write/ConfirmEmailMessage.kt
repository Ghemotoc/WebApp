/*
 * Write for somebody who joined on this phone and hasn't confirmed the email yet (S1-E16-66; board X51
 * of 1 Jan 2027). Before this, the page asked them to join a second time.
 * Who calls it: WriteRoot, for a visitor while GhemotocBackend.waitingLink holds an address.
 * What it calls next: WaitingLinkKeeper; the routes LogIn and Join.
 *
 * The address shows partly hidden and "Send the link again" always gets the same answer, so nobody
 * who borrows the phone learns whose account it is or whether there is one (Vera, 1 Jan 2027).
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.LinkAgainResult
import tech.ghemotoc.data.WaitingLink
import tech.ghemotoc.data.WaitingLinkKeeper
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__off__confirmAnswer
import tech.ghemotoc.ui.resources.appWrite__off__confirmBody
import tech.ghemotoc.ui.resources.appWrite__off__otherEmail
import tech.ghemotoc.ui.resources.auth__finishAccount__email__heading
import tech.ghemotoc.ui.resources.auth__signUp__errors__unreachable
import tech.ghemotoc.ui.resources.auth__signUp__sent__resend
import tech.ghemotoc.ui.resources.joinPrompt__dialog__logIn
import tech.ghemotoc.ui.signin.secondsUntil
import tech.ghemotoc.ui.signin.waitingText
import tech.ghemotoc.ui.theme.GhemotocIcons

/** What the page shows about sending again. @property result null until the button was pressed. */
data class SendingAgain(val isBusy: Boolean = false, val result: LinkAgainResult? = null)

/** Sends the link again, also while the phone turns. */
class ConfirmEmailViewModel(private val waitingLink: WaitingLinkKeeper) : ViewModel() {
    private val current = MutableStateFlow(SendingAgain())

    /** What the page shows. */
    val state: StateFlow<SendingAgain> = current.asStateFlow()

    /** "Send the link again". */
    fun sendAgain() {
        if (current.value.isBusy) return
        current.value = SendingAgain(isBusy = true)
        viewModelScope.launch { current.value = SendingAgain(result = waitingLink.sendAgain()) }
    }
}

/** What to do, and the three ways on. @param link where the link went, already partly hidden. */
@Composable
internal fun ConfirmEmailMessage(link: WaitingLink) {
    val waitingLink = LocalGhemotocBackend.current.waitingLink
    val model = viewModel(key = "confirm-email") { ConfirmEmailViewModel(waitingLink) }
    val state by model.state.collectAsStateWithLifecycle()
    val navigator = LocalAppNavigator.current
    StartMessage(
        stringResource(Res.string.auth__finishAccount__email__heading),
        stringResource(Res.string.appWrite__off__confirmBody, link.hiddenAddress),
        tile = GhemotocIcons.Write,
    ) {
        ButtonGroup {
            val secondsLeft = secondsUntil(link.canSendAgainAt)
            MainButton(
                waitingText(stringResource(Res.string.auth__signUp__sent__resend), secondsLeft),
                model::sendAgain,
                isResting = state.isBusy || secondsLeft > 0,
            )
            QuietButton(stringResource(Res.string.joinPrompt__dialog__logIn), onClick = { navigator.open(AppRoute.LogIn) })
        }
        state.result?.let { AnswerLine(it) }
        LinkButton(
            stringResource(Res.string.appWrite__off__otherEmail),
            onClick = {
                waitingLink.forget()
                navigator.open(AppRoute.Join)
            },
            isCentered = true,
        )
    }
}

/** How sending again ended, read out when it appears. */
@Composable
private fun AnswerLine(result: LinkAgainResult) = when (result) {
    LinkAgainResult.Answered -> SmallLine(
        stringResource(Res.string.appWrite__off__confirmAnswer),
        Modifier.semantics { liveRegion = LiveRegionMode.Polite },
    )
    LinkAgainResult.Offline -> ProblemLine(stringResource(Res.string.auth__signUp__errors__unreachable))
}
