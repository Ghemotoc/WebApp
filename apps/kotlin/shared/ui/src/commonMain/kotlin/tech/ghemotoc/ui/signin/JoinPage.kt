/*
 * Join free, and Almost there for a Google or Apple account (APPS-3f; boards H01 and H04).
 * Who calls it: SignInScreen.
 * What it calls next: JoinFlow for every change and press; JoinWaysPage before the form and
 * JoinOutcomes.kt after it; the shared Loading and Could not load states while the joining rules are read.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.JoinRules
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.UsernameAnswer
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__handle__checkFailed
import tech.ghemotoc.ui.resources.account__handle__checking
import tech.ghemotoc.ui.resources.account__handle__label
import tech.ghemotoc.ui.resources.account__handle__outcomes__invisible_characters
import tech.ghemotoc.ui.resources.account__handle__outcomes__looks_like_staff
import tech.ghemotoc.ui.resources.account__handle__outcomes__not_allowed
import tech.ghemotoc.ui.resources.account__handle__outcomes__reserved
import tech.ghemotoc.ui.resources.account__handle__outcomes__spaces
import tech.ghemotoc.ui.resources.account__handle__outcomes__taken
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_long
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_short
import tech.ghemotoc.ui.resources.appSignIn__available
import tech.ghemotoc.ui.resources.appSignIn__finish__cancel
import tech.ghemotoc.ui.resources.appSignIn__finish__heading
import tech.ghemotoc.ui.resources.appSignIn__finish__signedInAs
import tech.ghemotoc.ui.resources.appSignIn__joinWithEmail
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__ageCheckLine__AU
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__ageCheckLine__BR
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__ageCheckLine__GB
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__falseDate
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__label
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__parentNext
import tech.ghemotoc.ui.resources.auth__signUp__birthDate__tooltip
import tech.ghemotoc.ui.resources.auth__signUp__email__label
import tech.ghemotoc.ui.resources.auth__signUp__errors__birthDateInvalid
import tech.ghemotoc.ui.resources.auth__signUp__errors__birthDateMissing
import tech.ghemotoc.ui.resources.auth__signUp__errors__disposableEmail
import tech.ghemotoc.ui.resources.auth__signUp__errors__emailInvalid
import tech.ghemotoc.ui.resources.auth__signUp__errors__passwordLeaked
import tech.ghemotoc.ui.resources.auth__signUp__errors__passwordTooShort
import tech.ghemotoc.ui.resources.auth__signUp__errors__refused
import tech.ghemotoc.ui.resources.auth__signUp__errors__tooManyAttempts
import tech.ghemotoc.ui.resources.auth__signUp__errors__unreachable
import tech.ghemotoc.ui.resources.auth__signUp__password__hint
import tech.ghemotoc.ui.resources.auth__signUp__password__label
import tech.ghemotoc.ui.resources.auth__signUp__sent__resent
import tech.ghemotoc.ui.resources.auth__signUp__submit
import tech.ghemotoc.ui.resources.auth__signUp__submitting
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where the focus goes for each field of the form. */
internal class JoinFocus {
    private val requesters = JoinField.entries.associateWith { FocusRequester() }

    /** The place of one field. */
    fun of(field: JoinField): FocusRequester = requesters.getValue(field)
}

/**
 * Draws the step [flow] is on.
 *
 * @param company Continue with Google and Apple, or null on Almost there, which comes after them.
 * @param onLogIn opens Log in.
 */
@Composable
internal fun JoinPage(flow: JoinFlow, company: CompanySignInFlow?, modifier: Modifier, onLogIn: () -> Unit) {
    val state by flow.state.collectAsStateWithLifecycle()
    when (val step = state.step) {
        JoinStep.Ways -> if (company != null) JoinWaysPage(company, modifier, flow::openEmailForm, onLogIn)
        JoinStep.Form -> JoinForm(state, flow, modifier)
        else -> JoinOutcome(step, state, flow, modifier, onLogIn)
    }
}

/** The page with the questions, or the shared states while the joining rules are read. */
@Composable
private fun JoinForm(state: JoinState, flow: JoinFlow, modifier: Modifier) {
    val failedTries = rememberFailedTries(state.rules)
    val title = stringResource(if (flow.isFinishing) Res.string.appSignIn__finish__heading else Res.string.appSignIn__joinWithEmail)
    val account = flow.accountEmail?.let { stringResource(Res.string.appSignIn__finish__signedInAs, it) }
    // Almost there has nothing before it: its way out is Cancel.
    FormPage(title, modifier, line = account, onBack = if (flow.isFinishing) null else flow::backToWays) {
        when (val rules = state.rules) {
            is ScreenState.Ready -> JoinQuestions(state, rules.value, flow)
            is ScreenState.Problem -> CouldNotLoad(rules.problem, failedTries, onTryAgain = flow::loadRules)
            // The repository never answers Empty.
            else -> LoadingPlaceholder(pageName = title) { JoinSkeleton() }
        }
    }
}

/** The questions, the Terms line and the button. */
@Composable
private fun JoinQuestions(state: JoinState, rules: JoinRules, flow: JoinFlow) {
    val focus = remember { JoinFocus() }
    LaunchedEffect(state.problemRound) {
        if (state.problemRound > 0) state.firstProblem?.let { focus.of(it).requestFocus() }
    }
    if (!flow.isFinishing) AccountFields(state, focus, flow::change)
    UsernameField(state, focus, flow::change)
    BirthDatePart(state, rules, focus, flow::change)
    TermsLine()
    state.message?.let { ProblemLine(stringResource(textFor(it))) }
    BusyButton(Res.string.auth__signUp__submit, Res.string.auth__signUp__submitting, state.isBusy, flow::submit)
    if (flow.isFinishing) {
        LinkLine { LinkButton(stringResource(Res.string.appSignIn__finish__cancel), flow::cancel, isResting = state.isBusy) }
    }
}

/** Email and password. */
@Composable
private fun AccountFields(state: JoinState, focus: JoinFocus, onChange: (JoinField, String) -> Unit) {
    EmailField(
        stringResource(Res.string.auth__signUp__email__label),
        state.form.email,
        { onChange(JoinField.Email, it) },
        ContentType.NewUsername + ContentType.EmailAddress,
        Modifier.focusRequester(focus.of(JoinField.Email)),
        problem = problemWords(state, JoinField.Email),
    )
    PasswordField(
        stringResource(Res.string.auth__signUp__password__label),
        state.form.password,
        { onChange(JoinField.Password, it) },
        ContentType.NewPassword,
        Modifier.focusRequester(focus.of(JoinField.Password)),
        problem = problemWords(state, JoinField.Password),
        hint = stringResource(Res.string.auth__signUp__password__hint),
    )
}

/** The username, with the database's answer under it; its rules show only when it is refused. */
@Composable
private fun UsernameField(state: JoinState, focus: JoinFocus, onChange: (JoinField, String) -> Unit) {
    val check = state.username
    val answer = (check as? UsernameCheck.Answered)?.answer
    val isFree = answer == UsernameAnswer.Free
    val hint = when {
        check == UsernameCheck.Asking -> stringResource(Res.string.account__handle__checking)
        check == UsernameCheck.NoAnswer -> stringResource(Res.string.account__handle__checkFailed)
        isFree -> stringResource(Res.string.appSignIn__available)
        else -> null
    }
    TextField(
        stringResource(Res.string.account__handle__label),
        state.form.username,
        { onChange(JoinField.Username, it) },
        fieldModifier = Modifier.focusRequester(focus.of(JoinField.Username)),
        typing = FieldTyping(
            // Ascii: a username lives in addresses, and the keyboard shouldn't correct it.
            KeyboardOptions(
                autoCorrectEnabled = false,
                keyboardType = KeyboardType.Ascii,
                imeAction = ImeAction.Next,
            ),
        ),
        problem = answer?.let { usernameProblem(it) }?.let { stringResource(it) },
        hint = hint,
        trailing = if (isFree) ({ FreeTick() }) else null,
    )
}

/** The tick in the field; the line under it says the same in words. */
@Composable
private fun FreeTick() =
    Icon(GhemotocIcons.Check, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.heading)

/** The date of birth: the boxes, why it is asked, and what follows from the date. */
@Composable
private fun BirthDatePart(
    state: JoinState,
    rules: JoinRules,
    focus: JoinFocus,
    onChange: (JoinField, String) -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        Text(
            stringResource(Res.string.auth__signUp__birthDate__label),
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
        )
        val problem = problemWords(state, JoinField.Day)
            ?: problemWords(state, JoinField.Month)
            ?: problemWords(state, JoinField.Year)
        BirthDateFields(state.form, focus, problem, onChange)
        if (problem != null) ProblemLine(problem)
        val why = stringResource(Res.string.auth__signUp__birthDate__tooltip)
        HintLine("$why ${stringResource(Res.string.auth__signUp__birthDate__falseDate)}")
        state.parentAge?.let { HintLine(stringResource(Res.string.auth__signUp__birthDate__parentNext, "$it")) }
        if (rules.needsAgeCheck) ageCheckLine(rules.country)?.let { HintLine(stringResource(it)) }
    }
}

/** What is wrong with [field], in words, or null. */
@Composable
private fun problemWords(state: JoinState, field: JoinField): String? =
    state.problems[field]?.let { stringResource(textFor(it)) }

/** Each problem's words. */
private fun textFor(problem: JoinProblem): StringResource = when (problem) {
    JoinProblem.EmailInvalid -> Res.string.auth__signUp__errors__emailInvalid
    JoinProblem.ThrowawayEmail -> Res.string.auth__signUp__errors__disposableEmail
    JoinProblem.PasswordTooShort -> Res.string.auth__signUp__errors__passwordTooShort
    JoinProblem.PasswordLeaked -> Res.string.auth__signUp__errors__passwordLeaked
    JoinProblem.BirthDateMissing -> Res.string.auth__signUp__errors__birthDateMissing
    JoinProblem.BirthDateInvalid -> Res.string.auth__signUp__errors__birthDateInvalid
}

/** Each message's words. */
internal fun textFor(message: JoinMessage): StringResource = when (message) {
    JoinMessage.Refused -> Res.string.auth__signUp__errors__refused
    JoinMessage.TooManyTries -> Res.string.auth__signUp__errors__tooManyAttempts
    JoinMessage.Unreachable -> Res.string.auth__signUp__errors__unreachable
    JoinMessage.SentAgain -> Res.string.auth__signUp__sent__resent
}

/** Why a username can't be used, or null when it can. */
private fun usernameProblem(answer: UsernameAnswer): StringResource? = when (answer) {
    UsernameAnswer.Free -> null
    UsernameAnswer.TooShort -> Res.string.account__handle__outcomes__too_short
    UsernameAnswer.TooLong -> Res.string.account__handle__outcomes__too_long
    UsernameAnswer.InvisibleCharacters -> Res.string.account__handle__outcomes__invisible_characters
    UsernameAnswer.Spaces -> Res.string.account__handle__outcomes__spaces
    UsernameAnswer.LooksOfficial -> Res.string.account__handle__outcomes__looks_like_staff
    UsernameAnswer.Reserved -> Res.string.account__handle__outcomes__reserved
    UsernameAnswer.NotAllowed -> Res.string.account__handle__outcomes__not_allowed
    UsernameAnswer.Taken -> Res.string.account__handle__outcomes__taken
}

/** The law's age check after joining, in the countries that have one. */
private fun ageCheckLine(country: String?): StringResource? = when (country) {
    "GB" -> Res.string.auth__signUp__birthDate__ageCheckLine__GB
    "AU" -> Res.string.auth__signUp__birthDate__ageCheckLine__AU
    "BR" -> Res.string.auth__signUp__birthDate__ageCheckLine__BR
    else -> null
}
