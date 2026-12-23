/*
 * Settings › Delete account (APPS-ME-2; story S1-E13-03, boards J16, J17 and J17b). Both stores
 * ask for it inside the app when the app lets people join (App Review Guideline 5.1.1(v); Google
 * Play, User Data policy).
 * Who calls it: SettingsPartScreen.
 * What it calls next: DeleteAccountModel. Once the account is closed, AccountClosingGate shows the
 * closing page in place of every screen.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LabelledField
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.accountDeletion__confirm__delete
import tech.ghemotoc.ui.resources.accountDeletion__confirm__failures__deleteFailed
import tech.ghemotoc.ui.resources.accountDeletion__confirm__failures__failed
import tech.ghemotoc.ui.resources.accountDeletion__confirm__failures__signInAgain
import tech.ghemotoc.ui.resources.accountDeletion__confirm__failures__wrongPassword
import tech.ghemotoc.ui.resources.accountDeletion__confirm__heading
import tech.ghemotoc.ui.resources.accountDeletion__confirm__keep
import tech.ghemotoc.ui.resources.accountDeletion__confirm__logInAgainHint
import tech.ghemotoc.ui.resources.accountDeletion__confirm__logInAgainLabel
import tech.ghemotoc.ui.resources.accountDeletion__confirm__typeLabel
import tech.ghemotoc.ui.resources.accountDeletion__confirm__typeMissing
import tech.ghemotoc.ui.resources.accountDeletion__confirm__typeWrong
import tech.ghemotoc.ui.resources.accountDeletion__settings__deleteHint
import tech.ghemotoc.ui.resources.accountDeletion__settings__heading
import tech.ghemotoc.ui.resources.accountDeletion__settings__intro
import tech.ghemotoc.ui.resources.accountDeletion__settings__staysHint
import tech.ghemotoc.ui.resources.accountDeletion__settings__staysLabel
import tech.ghemotoc.ui.resources.appProfile__codeOnItsWay
import tech.ghemotoc.ui.resources.appProfile__opensInBrowser
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__expired
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__label
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__missing
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__newCode
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__wrong
import tech.ghemotoc.ui.resources.auth__signIn__emailMeCode
import tech.ghemotoc.ui.resources.auth__signIn__password
import tech.ghemotoc.ui.resources.auth__signIn__passwordMissing
import tech.ghemotoc.ui.resources.auth__signIn__submit
import tech.ghemotoc.ui.resources.auth__signIn__submitting
import tech.ghemotoc.ui.resources.auth__signIn__tooManyAttempts
import tech.ghemotoc.ui.resources.notifications__actions__downloadMyData
import tech.ghemotoc.ui.signin.BusyButton
import tech.ghemotoc.ui.signin.CodeField
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.signin.PasswordField
import tech.ghemotoc.ui.signin.SendAgainButton
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun DeleteAccountScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "delete-account") { DeleteAccountViewModel(backend) }.model
    val page by model.loader.state.collectAsStateWithLifecycle()
    val state by model.state.collectAsStateWithLifecycle()
    // Closed: whoever keeps the account later comes back to Settings, not to this page.
    LaunchedEffect(state.isDone) { if (state.isDone) navigator.back() }
    val title = stringResource(Res.string.accountDeletion__settings__heading)
    SettingsFrame(title, modifier) {
        LibraryPage(page, title, model.loader::tryAgain, { SettingsSkeleton() }, signedOut = { JoinOrLogIn() }) {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
                WhatHappens(it.deletionDays)
                when (state.step) {
                    DeleteAccountStep.Password -> PasswordStep(state, model)
                    DeleteAccountStep.Code -> CodeStep(state, model)
                    DeleteAccountStep.Username -> UsernameStep(state, model, it, navigator::back)
                }
            }
        }
    }
}

/** What goes, when, and what stays. */
@Composable
private fun WhatHappens(deletionDays: Int) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        PageText(pluralStringResource(Res.plurals.accountDeletion__settings__intro, deletionDays, deletionDays))
        PageText(stringResource(Res.string.accountDeletion__settings__deleteHint))
        DownloadDataLink()
        SectionHeading(stringResource(Res.string.accountDeletion__settings__staysLabel))
        PageText(stringResource(Res.string.accountDeletion__settings__staysHint))
    }
}

/** "Download data", which the website does for now. */
@Composable
internal fun DownloadDataLink() {
    val browser = LocalUriHandler.current
    Column {
        LinkButton(
            stringResource(Res.string.notifications__actions__downloadMyData),
            onClick = { browser.openUri(GhemotocBrand.siteUrl + "/settings") },
        )
        HintLine(stringResource(Res.string.appProfile__opensInBrowser))
    }
}

/** Log in again with the password, or ask for a code. */
@Composable
private fun PasswordStep(state: DeleteAccountState, model: DeleteAccountModel) {
    val focus = remember { FocusRequester() }
    FocusOnMessage(state, focus)
    ConfirmSection(Res.string.accountDeletion__confirm__logInAgainLabel) {
        PageText(stringResource(Res.string.accountDeletion__confirm__logInAgainHint))
        PasswordField(
            stringResource(Res.string.auth__signIn__password),
            state.password,
            model::changePassword,
            ContentType.Password,
            Modifier.focusRequester(focus),
            problem = messageAt(state, fieldOf(DeleteAccountStep.Password)),
            onDone = model::submitPassword,
        )
        FormMessage(state)
        LogInButton(state, model::submitPassword)
        SendAgainButton(
            stringResource(Res.string.auth__signIn__emailMeCode),
            state.canSendAgainAt,
            state.isBusy,
            model::sendCode,
        )
    }
}

/** The six digits from the email. */
@Composable
private fun CodeStep(state: DeleteAccountState, model: DeleteAccountModel) {
    ConfirmSection(Res.string.accountDeletion__confirm__logInAgainLabel) {
        PageText(stringResource(Res.string.appProfile__codeOnItsWay))
        CodeField(
            stringResource(Res.string.auth__signIn__codeCard__label),
            state.code,
            model::changeCode,
            problem = messageAt(state, fieldOf(DeleteAccountStep.Code)),
            onDone = model::submitCode,
        )
        FormMessage(state)
        LogInButton(state, model::submitCode)
        SendAgainButton(
            stringResource(Res.string.auth__signIn__codeCard__newCode),
            state.canSendAgainAt,
            state.isBusy,
            model::sendCode,
        )
    }
}

/** Type the username, then delete; or keep the account. */
@Composable
private fun UsernameStep(
    state: DeleteAccountState,
    model: DeleteAccountModel,
    facts: DeleteAccountFacts,
    onKeep: () -> Unit,
) {
    val focus = remember { FocusRequester() }
    FocusOnMessage(state, focus)
    val handle = facts.handle
    ConfirmSection(Res.string.accountDeletion__confirm__heading) {
        if (handle != null) {
            LabelledField(
                stringResource(Res.string.accountDeletion__confirm__typeLabel, handle),
                state.username,
                model::changeUsername,
                fieldModifier = Modifier.focusRequester(focus),
                typing = FieldTyping(exactKeyboard, model::delete),
                problem = messageAt(state, fieldOf(DeleteAccountStep.Username), handle),
            )
        }
        FormMessage(state)
        MainButton(
            pluralStringResource(Res.plurals.accountDeletion__confirm__delete, facts.deletionDays, facts.deletionDays),
            model::delete,
            Modifier.fillMaxWidth(),
            isResting = state.isBusy,
        )
        QuietButton(
            stringResource(Res.string.accountDeletion__confirm__keep),
            onKeep,
            Modifier.fillMaxWidth(),
            isResting = state.isBusy,
        )
    }
}

/** A username is typed letter by letter: no corrections and no capital at the start. */
private val exactKeyboard = KeyboardOptions(
    capitalization = KeyboardCapitalization.None,
    autoCorrectEnabled = false,
    imeAction = ImeAction.Done,
)

/** The step's heading and its fields. */
@Composable
private fun ConfirmSection(title: StringResource, content: @Composable ColumnScope.() -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
        SectionHeading(stringResource(title))
        content()
    }
}

/** "Log in", for a password and for a code. */
@Composable
private fun LogInButton(state: DeleteAccountState, onClick: () -> Unit) =
    BusyButton(Res.string.auth__signIn__submit, Res.string.auth__signIn__submitting, state.isBusy, onClick)

/** The focus goes to the field the message is about, so a screen reader lands there too. */
@Composable
private fun FocusOnMessage(state: DeleteAccountState, focus: FocusRequester) {
    LaunchedEffect(state.messageRound) {
        if (state.message in fieldOf(state.step)) focus.requestFocus()
    }
}

/** The messages that belong at the field of [step] instead of above its button. */
private fun fieldOf(step: DeleteAccountStep): Set<DeleteAccountMessage> = when (step) {
    DeleteAccountStep.Password -> setOf(DeleteAccountMessage.PasswordMissing, DeleteAccountMessage.WrongPassword)
    DeleteAccountStep.Code ->
        setOf(DeleteAccountMessage.CodeMissing, DeleteAccountMessage.WrongCode, DeleteAccountMessage.ExpiredCode)
    DeleteAccountStep.Username -> setOf(DeleteAccountMessage.UsernameMissing, DeleteAccountMessage.WrongUsername)
}

/** The message's words when it is one of [here], else null. */
@Composable
private fun messageAt(state: DeleteAccountState, here: Set<DeleteAccountMessage>, handle: String = ""): String? =
    state.message?.takeIf { it in here }?.let { stringResource(textFor(it), handle) }

/** A message about the whole step, above its button. */
@Composable
private fun FormMessage(state: DeleteAccountState) {
    val message = state.message?.takeIf { it !in fieldOf(state.step) } ?: return
    ProblemLine(stringResource(textFor(message)))
}

/** Each message's words; the two about the username also take it. */
private fun textFor(message: DeleteAccountMessage): StringResource = when (message) {
    DeleteAccountMessage.PasswordMissing -> Res.string.auth__signIn__passwordMissing
    DeleteAccountMessage.WrongPassword -> Res.string.accountDeletion__confirm__failures__wrongPassword
    DeleteAccountMessage.CodeMissing -> Res.string.auth__signIn__codeCard__missing
    DeleteAccountMessage.WrongCode -> Res.string.auth__signIn__codeCard__wrong
    DeleteAccountMessage.ExpiredCode -> Res.string.auth__signIn__codeCard__expired
    DeleteAccountMessage.TooManyTries -> Res.string.auth__signIn__tooManyAttempts
    DeleteAccountMessage.CouldNotLogIn -> Res.string.accountDeletion__confirm__failures__failed
    DeleteAccountMessage.LogInAgain -> Res.string.accountDeletion__confirm__failures__signInAgain
    DeleteAccountMessage.UsernameMissing -> Res.string.accountDeletion__confirm__typeMissing
    DeleteAccountMessage.WrongUsername -> Res.string.accountDeletion__confirm__typeWrong
    DeleteAccountMessage.CouldNotDelete -> Res.string.accountDeletion__confirm__failures__deleteFailed
}
