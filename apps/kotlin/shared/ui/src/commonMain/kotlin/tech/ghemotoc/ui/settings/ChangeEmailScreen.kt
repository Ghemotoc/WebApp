/*
 * Settings › Change email: the new address, then the code from each inbox (S1-E16-22; story
 * S1-E2-05 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: ChangeEmailModel.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__ageCheck__continue
import tech.ghemotoc.ui.resources.account__email__addressInUse
import tech.ghemotoc.ui.resources.account__email__change
import tech.ghemotoc.ui.resources.account__email__changeFailed
import tech.ghemotoc.ui.resources.account__email__changed
import tech.ghemotoc.ui.resources.account__email__checkingCodes
import tech.ghemotoc.ui.resources.account__email__codeHint
import tech.ghemotoc.ui.resources.account__email__codesCheckFailed
import tech.ghemotoc.ui.resources.account__email__confirmCodes
import tech.ghemotoc.ui.resources.account__email__currentCodeLabel
import tech.ghemotoc.ui.resources.account__email__invalidAddress
import tech.ghemotoc.ui.resources.account__email__missing
import tech.ghemotoc.ui.resources.account__email__newCodeLabel
import tech.ghemotoc.ui.resources.account__email__newHint
import tech.ghemotoc.ui.resources.account__email__newLabel
import tech.ghemotoc.ui.resources.account__email__sameAddress
import tech.ghemotoc.ui.resources.account__email__sendNewCodes
import tech.ghemotoc.ui.resources.account__email__sending
import tech.ghemotoc.ui.resources.account__email__tooManyAttempts
import tech.ghemotoc.ui.resources.account__email__wrongCode
import tech.ghemotoc.ui.resources.appLibrary__done
import tech.ghemotoc.ui.resources.appSettings__anotherAddress
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__missing
import tech.ghemotoc.ui.signin.BusyButton
import tech.ghemotoc.ui.signin.CodeField
import tech.ghemotoc.ui.signin.EmailField
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.LinkLine
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.signin.SendAgainButton
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun ChangeEmailScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "change-email") { ChangeEmailViewModel(backend) }.model
    val page by model.loader.state.collectAsStateWithLifecycle()
    val state by model.state.collectTyped()
    val title = stringResource(Res.string.account__email__change)
    SettingsFrame(title, modifier) {
        LibraryPage(page, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
                when {
                    state.isDone -> Changed(state.newAddress)
                    state.step == ChangeEmailStep.NewAddress -> AddressStep(state, model)
                    // A new step is a new code field, which takes the focus again.
                    else -> key(state.step) { CodeStep(state, model) }
                }
            }
        }
    }
}

/** The new address. */
@Composable
private fun AddressStep(state: ChangeEmailState, model: ChangeEmailModel) {
    val focus = remember { FocusRequester() }
    LaunchedEffect(state.messageRound) { if (state.message in addressProblems) focus.requestFocus() }
    PageText(stringResource(Res.string.account__email__newHint))
    EmailField(
        stringResource(Res.string.account__email__newLabel),
        state.newAddress,
        model::changeAddress,
        ContentType.EmailAddress,
        Modifier.focusRequester(focus),
        problem = state.message?.takeIf { it in addressProblems }?.let { stringResource(textFor(it)) },
        onDone = model::sendCodes,
    )
    StepProblem(state, addressProblems)
    BusyButton(Res.string.account__email__change, Res.string.account__email__sending, state.isBusy, model::sendCodes)
}

/** The code from one of the two inboxes. */
@Composable
private fun CodeStep(state: ChangeEmailState, model: ChangeEmailModel) {
    val isFirst = state.step == ChangeEmailStep.CurrentCode
    val label = if (isFirst) Res.string.account__email__currentCodeLabel else Res.string.account__email__newCodeLabel
    SectionTitle(stringResource(label))
    PageText(stringResource(Res.string.account__email__codeHint, if (isFirst) state.currentAddress else state.newAddress))
    CodeField(
        stringResource(label),
        state.code,
        model::changeCode,
        problem = state.message?.takeIf { it in codeProblems }?.let { stringResource(textFor(it)) },
        onDone = model::submitCode,
    )
    StepProblem(state, codeProblems)
    val button = if (isFirst) Res.string.account__ageCheck__continue else Res.string.account__email__confirmCodes
    BusyButton(button, Res.string.account__email__checkingCodes, state.isBusy, model::submitCode)
    SendAgainButton(stringResource(Res.string.account__email__sendNewCodes), state.canSendAgainAt, state.isBusy, model::sendCodes)
    LinkLine { LinkButton(stringResource(Res.string.appSettings__anotherAddress), model::typeAnotherAddress) }
}

/** The address has changed; read out as it appears. */
@Composable
private fun Changed(address: String) {
    val navigator = LocalAppNavigator.current
    Text(
        stringResource(Res.string.account__email__changed, address),
        Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
    )
    ButtonGroup { MainButton(stringResource(Res.string.appLibrary__done), navigator::back) }
}

/** Messages at the address field, and at the code. */
private val addressProblems = setOf(
    ChangeEmailMessage.AddressMissing,
    ChangeEmailMessage.SameAddress,
    ChangeEmailMessage.InvalidAddress,
    ChangeEmailMessage.AddressInUse,
)
private val codeProblems = setOf(ChangeEmailMessage.CodeMissing, ChangeEmailMessage.WrongCode)

/** A message about the whole step, above its button. */
@Composable
private fun StepProblem(state: ChangeEmailState, atTheField: Set<ChangeEmailMessage>) {
    val message = state.message?.takeIf { it !in atTheField } ?: return
    ProblemLine(stringResource(textFor(message)))
}

private fun textFor(message: ChangeEmailMessage): StringResource = when (message) {
    ChangeEmailMessage.AddressMissing -> Res.string.account__email__missing
    ChangeEmailMessage.SameAddress -> Res.string.account__email__sameAddress
    ChangeEmailMessage.InvalidAddress -> Res.string.account__email__invalidAddress
    ChangeEmailMessage.AddressInUse -> Res.string.account__email__addressInUse
    ChangeEmailMessage.TooManyTries -> Res.string.account__email__tooManyAttempts
    ChangeEmailMessage.CouldNotSend -> Res.string.account__email__changeFailed
    ChangeEmailMessage.CodeMissing -> Res.string.auth__signIn__codeCard__missing
    ChangeEmailMessage.WrongCode -> Res.string.account__email__wrongCode
    ChangeEmailMessage.CouldNotCheck -> Res.string.account__email__codesCheckFailed
}
