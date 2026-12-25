/*
 * Log in, step by step (APPS-3f; boards H05 and H05c to H05h, H06 Reset password).
 * Who calls it: SignInScreen.
 * What it calls next: LogInFlow for every press; CompanyButtons; the shared fields and buttons.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MessagePage
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SmallLine
import tech.ghemotoc.ui.components.onOwnLine
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appSignIn__discord
import tech.ghemotoc.ui.resources.appSignIn__linkHour
import tech.ghemotoc.ui.resources.appSignIn__paused__body
import tech.ghemotoc.ui.resources.appSignIn__paused__heading
import tech.ghemotoc.ui.resources.appSignIn__websiteOnly
import tech.ghemotoc.ui.resources.auth__forgot__body
import tech.ghemotoc.ui.resources.auth__forgot__email
import tech.ghemotoc.ui.resources.auth__forgot__heading
import tech.ghemotoc.ui.resources.auth__forgot__resend
import tech.ghemotoc.ui.resources.auth__forgot__sentBody
import tech.ghemotoc.ui.resources.auth__forgot__sentHeading
import tech.ghemotoc.ui.resources.auth__forgot__spam
import tech.ghemotoc.ui.resources.auth__forgot__submit
import tech.ghemotoc.ui.resources.auth__forgot__submitting
import tech.ghemotoc.ui.resources.auth__signIn__banned
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__back
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__expired
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__heading
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__label
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__missing
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__newCode
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__newCodeIn
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__sentTo
import tech.ghemotoc.ui.resources.auth__signIn__codeCard__wrong
import tech.ghemotoc.ui.resources.auth__signIn__email
import tech.ghemotoc.ui.resources.auth__signIn__emailMeCode
import tech.ghemotoc.ui.resources.auth__signIn__emailMissing
import tech.ghemotoc.ui.resources.auth__signIn__forgot
import tech.ghemotoc.ui.resources.auth__signIn__heading
import tech.ghemotoc.ui.resources.auth__signIn__join
import tech.ghemotoc.ui.resources.auth__signIn__newHere
import tech.ghemotoc.ui.resources.auth__signIn__notConfirmed
import tech.ghemotoc.ui.resources.auth__signIn__password
import tech.ghemotoc.ui.resources.auth__signIn__passwordMissing
import tech.ghemotoc.ui.resources.auth__signIn__resetPassword
import tech.ghemotoc.ui.resources.auth__signIn__submit
import tech.ghemotoc.ui.resources.auth__signIn__submitting
import tech.ghemotoc.ui.resources.auth__signIn__tooManyAttempts
import tech.ghemotoc.ui.resources.auth__signIn__unreachable
import tech.ghemotoc.ui.resources.auth__signIn__wrongDetailsTitle

/**
 * Draws the step [flow] is on.
 *
 * @param company Continue with Google and Apple.
 * @param onJoin opens Join free.
 */
@Composable
internal fun LogInPage(flow: LogInFlow, company: CompanySignInFlow, modifier: Modifier, onJoin: () -> Unit) {
    val state by flow.state.collectAsStateWithLifecycle()
    when (state.step) {
        LogInStep.Form -> LogInForm(state, flow, company, modifier, onJoin)
        LogInStep.Code -> CodeStep(state, flow, modifier)
        LogInStep.Paused -> PausedStep(state, flow, modifier)
        LogInStep.Reset -> ResetStep(state, flow, modifier)
        LogInStep.ResetSent -> ResetSentStep(state, flow, modifier)
    }
}

/** Google and Apple, email and password, or a code by email. */
@Composable
private fun LogInForm(state: LogInState, flow: LogInFlow, company: CompanySignInFlow, modifier: Modifier, onJoin: () -> Unit) {
    FormPage(stringResource(Res.string.auth__signIn__heading), modifier) {
        CompanyButtonsOrForm(company)
        EmailAndPassword(state, flow)
        FormMessage(state.message)
        BusyButton(Res.string.auth__signIn__submit, Res.string.auth__signIn__submitting, state.isBusy, flow::submitPassword)
        LinkLine {
            val isCodeResting = state.isBusy || secondsUntil(state.canSendAgainAt) > 0
            LinkButton(stringResource(Res.string.auth__signIn__emailMeCode), flow::sendCode, isResting = isCodeResting)
            LinkButton(stringResource(Res.string.auth__signIn__forgot), flow::openReset)
        }
        // Discord is on the website only; its members have an email address too.
        SmallLine(stringResource(Res.string.appSignIn__discord))
        OtherWay(stringResource(Res.string.auth__signIn__newHere), stringResource(Res.string.auth__signIn__join), onJoin)
    }
}

/** The two fields; the focus goes to the one the message is about, so a screen reader lands there too. */
@Composable
private fun EmailAndPassword(state: LogInState, flow: LogInFlow) {
    val emailFocus = remember { FocusRequester() }
    val passwordFocus = remember { FocusRequester() }
    LaunchedEffect(state.messageRound) {
        when (state.message) {
            LogInMessage.EmailMissing -> emailFocus.requestFocus()
            LogInMessage.PasswordMissing -> passwordFocus.requestFocus()
            else -> Unit
        }
    }
    EmailField(
        stringResource(Res.string.auth__signIn__email),
        state.email,
        flow::changeEmail,
        ContentType.Username + ContentType.EmailAddress,
        Modifier.focusRequester(emailFocus),
        problem = wordsFor(state.message, LogInMessage.EmailMissing),
    )
    PasswordField(
        stringResource(Res.string.auth__signIn__password),
        state.password,
        flow::changePassword,
        ContentType.Password,
        Modifier.focusRequester(passwordFocus),
        problem = wordsFor(state.message, LogInMessage.PasswordMissing),
        onDone = flow::submitPassword,
    )
}

/** The six digits from the email. An expired code never works again, so the button sends a new one. */
@Composable
private fun CodeStep(state: LogInState, flow: LogInFlow, modifier: Modifier) {
    val sentTo = onOwnLine(state.email.trim(), stringResource(Res.string.auth__signIn__codeCard__sentTo, state.email.trim()))
    FormPage(stringResource(Res.string.auth__signIn__codeCard__heading), modifier, line = sentTo, onBack = flow::backToForm) {
        CodeField(
            stringResource(Res.string.auth__signIn__codeCard__label),
            state.code,
            flow::changeCode,
            problem = state.message?.takeIf { it in codeProblems }?.let { stringResource(textFor(it)) },
            onDone = flow::submitCode,
        )
        FormMessage(state.message)
        if (state.message == LogInMessage.ExpiredCode) {
            ButtonGroup { MainButton(stringResource(Res.string.auth__signIn__codeCard__newCode), flow::sendCode, isResting = state.isBusy) }
        } else {
            BusyButton(Res.string.auth__signIn__submit, Res.string.auth__signIn__submitting, state.isBusy, flow::submitCode)
            NewCodeLine(state, flow::sendCode)
        }
        BackToLogInLink(flow::backToForm)
    }
}

/** When another code can be sent, then the link that sends it. */
@Composable
private fun NewCodeLine(state: LogInState, onSend: () -> Unit) {
    val secondsLeft = secondsUntil(state.canSendAgainAt)
    if (secondsLeft > 0) {
        SmallLine(stringResource(Res.string.auth__signIn__codeCard__newCodeIn, clockText(secondsLeft)))
    } else {
        LinkLine { LinkButton(stringResource(Res.string.auth__signIn__codeCard__newCode), onSend, isResting = state.isBusy) }
    }
}

/** Too many wrong tries: when to come back, and the way out now. */
@Composable
private fun PausedStep(state: LogInState, flow: LogInFlow, modifier: Modifier) {
    MessagePage(
        stringResource(Res.string.appSignIn__paused__heading),
        modifier,
        line = pluralStringResource(Res.plurals.appSignIn__paused__body, state.pausedMinutes, state.pausedMinutes),
        onBack = flow::backToForm,
    ) {
        ButtonGroup(isStacked = true) {
            MainButton(stringResource(Res.string.auth__signIn__resetPassword), flow::openReset)
            QuietButton(stringResource(Res.string.auth__signIn__codeCard__back), flow::backToForm)
        }
    }
}

/** Asks for the email a reset link goes to; the new password is set on the website. */
@Composable
private fun ResetStep(state: LogInState, flow: LogInFlow, modifier: Modifier) {
    val line = "${stringResource(Res.string.auth__forgot__body)} ${stringResource(Res.string.appSignIn__linkHour)}"
    FormPage(stringResource(Res.string.auth__forgot__heading), modifier, line, onBack = flow::backToForm) {
        EmailField(
            stringResource(Res.string.auth__forgot__email),
            state.email,
            flow::changeEmail,
            ContentType.EmailAddress,
            problem = wordsFor(state.message, LogInMessage.EmailMissing),
            onDone = flow::sendResetLink,
        )
        FormMessage(state.message)
        BusyButton(Res.string.auth__forgot__submit, Res.string.auth__forgot__submitting, state.isBusy, flow::sendResetLink)
        BackToLogInLink(flow::backToForm)
    }
}

/** The reset link is on its way, said the same whether or not the address has an account. */
@Composable
private fun ResetSentStep(state: LogInState, flow: LogInFlow, modifier: Modifier) {
    MessagePage(
        stringResource(Res.string.auth__forgot__sentHeading),
        modifier,
        line = stringResource(Res.string.auth__forgot__sentBody, state.email.trim()),
        note = stringResource(Res.string.auth__forgot__spam),
        onBack = flow::backToForm,
    ) {
        EmailOnItsWayButtons(
            stringResource(Res.string.auth__forgot__resend),
            state.canSendAgainAt,
            state.isBusy,
            flow::sendResetLink,
        )
        FormMessage(state.message)
        LinkButton(stringResource(Res.string.auth__signIn__codeCard__back), flow::backToForm)
    }
}

/** The step's main button, saying what it is doing while it rests. */
@Composable
internal fun BusyButton(text: StringResource, busyText: StringResource, isBusy: Boolean, onClick: () -> Unit) {
    ButtonGroup { MainButton(stringResource(if (isBusy) busyText else text), onClick, isResting = isBusy) }
}

/** Messages shown at a field instead of above the button. */
private val fieldProblems = setOf(LogInMessage.EmailMissing, LogInMessage.PasswordMissing)
private val codeProblems = setOf(LogInMessage.CodeMissing, LogInMessage.WrongCode, LogInMessage.ExpiredCode)

/** A message about the whole form, above its button. */
@Composable
private fun FormMessage(message: LogInMessage?) {
    if (message == null || message in fieldProblems || message in codeProblems) return
    ProblemLine(stringResource(textFor(message)))
}

/** The words when the message is the one this field shows, else null. */
@Composable
private fun wordsFor(message: LogInMessage?, shownHere: LogInMessage): String? =
    if (message == shownHere) stringResource(textFor(message)) else null

/** Each message's words. */
private fun textFor(message: LogInMessage): StringResource = when (message) {
    LogInMessage.EmailMissing -> Res.string.auth__signIn__emailMissing
    LogInMessage.PasswordMissing -> Res.string.auth__signIn__passwordMissing
    LogInMessage.CodeMissing -> Res.string.auth__signIn__codeCard__missing
    LogInMessage.WrongDetails -> Res.string.auth__signIn__wrongDetailsTitle
    LogInMessage.WrongCode -> Res.string.auth__signIn__codeCard__wrong
    LogInMessage.ExpiredCode -> Res.string.auth__signIn__codeCard__expired
    LogInMessage.NotConfirmed -> Res.string.auth__signIn__notConfirmed
    LogInMessage.TooManyTries -> Res.string.auth__signIn__tooManyAttempts
    LogInMessage.Banned -> Res.string.auth__signIn__banned
    LogInMessage.WebsiteOnly -> Res.string.appSignIn__websiteOnly
    LogInMessage.Unreachable -> Res.string.auth__signIn__unreachable
}
