/*
 * Join free, and Almost there for a Google or Apple account (APPS-3f; board H01).
 * Who calls it: SignInScreen.
 * What it calls next: JoinFlow for every change and press; JoinOutcomes.kt for the pages after
 * the form; the shared Loading and Could not load states while the joining rules are read.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.JoinRules
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.UsernameAnswer
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LabelledField
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__handle__checkFailed
import tech.ghemotoc.ui.resources.account__handle__checking
import tech.ghemotoc.ui.resources.account__handle__free
import tech.ghemotoc.ui.resources.account__handle__label
import tech.ghemotoc.ui.resources.account__handle__outcomes__invisible_characters
import tech.ghemotoc.ui.resources.account__handle__outcomes__looks_like_staff
import tech.ghemotoc.ui.resources.account__handle__outcomes__not_allowed
import tech.ghemotoc.ui.resources.account__handle__outcomes__reserved
import tech.ghemotoc.ui.resources.account__handle__outcomes__spaces
import tech.ghemotoc.ui.resources.account__handle__outcomes__taken
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_long
import tech.ghemotoc.ui.resources.account__handle__outcomes__too_short
import tech.ghemotoc.ui.resources.appSignIn__finish__cancel
import tech.ghemotoc.ui.resources.appSignIn__finish__heading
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
import tech.ghemotoc.ui.resources.auth__signUp__heading
import tech.ghemotoc.ui.resources.auth__signUp__password__hint
import tech.ghemotoc.ui.resources.auth__signUp__password__label
import tech.ghemotoc.ui.resources.auth__signUp__sent__resent
import tech.ghemotoc.ui.resources.auth__signUp__submit
import tech.ghemotoc.ui.resources.auth__signUp__submitting
import tech.ghemotoc.ui.resources.auth__signUp__terms__after
import tech.ghemotoc.ui.resources.auth__signUp__terms__before
import tech.ghemotoc.ui.resources.auth__signUp__terms__middle
import tech.ghemotoc.ui.resources.auth__signUp__terms__privacyLink
import tech.ghemotoc.ui.resources.auth__signUp__terms__termsLink
import tech.ghemotoc.ui.resources.joinPrompt__dialog__haveAccount
import tech.ghemotoc.ui.resources.joinPrompt__dialog__logIn
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where the focus goes for each field of the form. */
internal class JoinFocus {
    private val requesters = JoinField.entries.associateWith { FocusRequester() }

    /** The place of one field. */
    fun of(field: JoinField): FocusRequester = requesters.getValue(field)
}

/**
 * Draws the step [flow] is on.
 * @param company Continue with Google and Apple, or null on Almost there, which comes after them.
 * @param onLogIn opens Log in.
 */
@Composable
internal fun JoinPage(flow: JoinFlow, company: CompanySignInFlow?, onLogIn: () -> Unit) {
    val state by flow.state.collectAsStateWithLifecycle()
    val failedTries = rememberFailedTries(state.rules)
    Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
        val step = state.step
        if (step != JoinStep.Form) {
            JoinOutcome(step, state, flow, onLogIn)
            return@Column
        }
        val heading = if (flow.isFinishing) Res.string.appSignIn__finish__heading else Res.string.auth__signUp__heading
        PageHeading(stringResource(heading))
        when (val rules = state.rules) {
            is ScreenState.Ready -> {
                company?.let { CompanyButtons(it) }
                JoinQuestions(state, rules.value, flow, onLogIn)
            }
            is ScreenState.Problem -> CouldNotLoad(rules.problem, failedTries, onTryAgain = flow::loadRules)
            // The repository never answers Empty.
            else -> LoadingPlaceholder(pageName = stringResource(heading)) { JoinSkeleton() }
        }
    }
}

/** The questions, the Terms line and Join free. */
@Composable
private fun JoinQuestions(state: JoinState, rules: JoinRules, flow: JoinFlow, onLogIn: () -> Unit) {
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
        LinkButton(stringResource(Res.string.appSignIn__finish__cancel), flow::cancel)
    } else {
        OtherWay(
            stringResource(Res.string.joinPrompt__dialog__haveAccount),
            stringResource(Res.string.joinPrompt__dialog__logIn),
            onLogIn,
        )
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

/** The username, with the database's answer under it. */
@Composable
private fun UsernameField(state: JoinState, focus: JoinFocus, onChange: (JoinField, String) -> Unit) {
    val check = state.username
    val answer = (check as? UsernameCheck.Answered)?.answer
    val typed = state.form.username.trim()
    val hint = when {
        check == UsernameCheck.Asking -> stringResource(Res.string.account__handle__checking)
        check == UsernameCheck.NoAnswer -> stringResource(Res.string.account__handle__checkFailed)
        answer == UsernameAnswer.Free -> stringResource(Res.string.account__handle__free, typed)
        else -> null
    }
    LabelledField(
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
    )
}

/** The date of birth: why it is asked, the boxes, and what follows from the date. */
@Composable
private fun BirthDatePart(
    state: JoinState,
    rules: JoinRules,
    focus: JoinFocus,
    onChange: (JoinField, String) -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(
            stringResource(Res.string.auth__signUp__birthDate__label),
            style = MaterialTheme.typography.labelLarge,
            color = GhemotocTokens.colors.heading,
        )
        HintLine(stringResource(Res.string.auth__signUp__birthDate__tooltip))
        BirthDateFields(state.form, focus, onChange)
        val problem = problemWords(state, JoinField.Day)
            ?: problemWords(state, JoinField.Month)
            ?: problemWords(state, JoinField.Year)
        if (problem != null) ProblemLine(problem)
        HintLine(stringResource(Res.string.auth__signUp__birthDate__falseDate))
        state.parentAge?.let { HintLine(stringResource(Res.string.auth__signUp__birthDate__parentNext, "$it")) }
        if (rules.needsAgeCheck) ageCheckLine(rules.country)?.let { HintLine(stringResource(it)) }
    }
}

/** "By joining you agree to the Terms. The Privacy notice explains…", with both as links. */
@Composable
private fun TermsLine() {
    val look = TextLinkStyles(
        SpanStyle(color = GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline),
    )
    val before = stringResource(Res.string.auth__signUp__terms__before)
    val terms = stringResource(Res.string.auth__signUp__terms__termsLink)
    val middle = stringResource(Res.string.auth__signUp__terms__middle)
    val privacy = stringResource(Res.string.auth__signUp__terms__privacyLink)
    val after = stringResource(Res.string.auth__signUp__terms__after)
    Text(
        buildAnnotatedString {
            append("$before ")
            withLink(LinkAnnotation.Url(legalPage("terms"), look)) { append(terms) }
            append("$middle ")
            withLink(LinkAnnotation.Url(legalPage("privacy"), look)) { append(privacy) }
            append(" $after")
        },
        style = MaterialTheme.typography.bodySmall,
        color = GhemotocTokens.colors.body,
    )
}

/** A legal page on the website; it opens in the reader's language by itself. */
internal fun legalPage(slug: String): String = "${GhemotocBrand.siteUrl}/legal/$slug"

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
