/*
 * What happens on Join free, without any drawing (APPS-3f; boards H01 and X04), and on Almost
 * there, which asks a Google or Apple account for its username and date of birth.
 * Who calls it: SignInViewModel, and JoinPage through it.
 * What it calls next: JoinRulesRepository (through readRules) before anything is typed, then
 * SignUpRepository.
 *
 * Someone the age rules refuse is told on the phone, before anything is sent, and every answer
 * is cleared (decided 17 Oct 2026; DOB-1, 9 Dec 2026). The database applies the rules again.
 */
package tech.ghemotoc.ui.signin

import kotlin.time.Duration.Companion.milliseconds
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.rules.AgeRuleOutcome
import tech.ghemotoc.core.rules.BirthDateOutcome
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.core.rules.ageOnDay
import tech.ghemotoc.core.rules.ageRuleOutcome
import tech.ghemotoc.core.rules.birthDateOutcome
import tech.ghemotoc.core.rules.isTooShortForUsername
import tech.ghemotoc.core.rules.joiningAge
import tech.ghemotoc.core.rules.romanianDay
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.JoinAnswers
import tech.ghemotoc.data.JoinResult
import tech.ghemotoc.data.JoinRule
import tech.ghemotoc.data.JoinRules
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SendEmailResult
import tech.ghemotoc.data.SignUpRepository
import tech.ghemotoc.data.UsernameAnswer
import tech.ghemotoc.data.WaitingLinkKeeper
import tech.ghemotoc.data.with

/** How long typing rests before the username is checked. */
private val usernameRest = 400.milliseconds

/** The page Join free shows. */
sealed interface JoinStep {
    /** The ways to join: Google, Apple or an email address (board X02). */
    data object Ways : JoinStep

    /** The questions. */
    data object Form : JoinStep

    /** @property country the code of a country where joining waits for the age check, or null. */
    data class ClosedCountry(val country: String?) : JoinStep

    /** Nobody under 13 joins. */
    data object Under13 : JoinStep

    /** Adults only for now. */
    data object AdultsOnly : JoinStep

    /** @property age the age this country's rule starts at. */
    data class UnderCountryAge(val age: Int) : JoinStep

    /** @property email where the link went. */
    data class EmailSent(val email: String) : JoinStep {
        override fun toString(): String = "EmailSent"
    }
}

/** What Join free has to say about the whole form; JoinPage holds the words. */
enum class JoinMessage { Refused, TooManyTries, Unreachable, SentAgain }

/**
 * Everything Join free shows.
 * @property rules loading, ready, or the problem that stops joining for now.
 * @property problemRound goes up with each press that found a problem, so the focus moves again.
 * @property parentAge the age under which a parent approves next, or null when nobody has to.
 */
data class JoinState(
    val rules: ScreenState<JoinRules> = ScreenState.Loading,
    val step: JoinStep = JoinStep.Ways,
    val form: JoinForm = JoinForm(),
    val problems: Map<JoinField, JoinProblem> = emptyMap(),
    val username: UsernameCheck = UsernameCheck.NotAsked,
    val message: JoinMessage? = null,
    val isBusy: Boolean = false,
    val problemRound: Int = 0,
    val parentAge: Int? = null,
    val canSendAgainAt: Instant? = null,
) {
    /** The first field with a problem, which gets the focus. */
    val firstProblem: JoinField?
        get() = JoinField.entries.firstOrNull { it in problems || (it == JoinField.Username && hasBadUsername) }

    private val hasBadUsername: Boolean
        get() = username is UsernameCheck.Answered && username.answer != UsernameAnswer.Free
}

/**
 * Runs Join free, or Almost there when [isFinishing].
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param readRules JoinRulesRepository.read() for the interface language.
 * @param language the app's language, kept as the account's language.
 * @param now the time, from the phone's clock.
 * @param isFinishing true for an account made with Google or Apple that hasn't joined yet.
 * @param waitingLink remembers on the phone where the link went (S1-E16-66).
 * @param onFinished the account has joined, or was dropped: the screen can close.
 */
class JoinFlow(
    private val scope: CoroutineScope,
    private val signUp: SignUpRepository,
    private val readRules: suspend () -> DataResult<JoinRules>,
    private val language: String,
    private val now: () -> Instant,
    val isFinishing: Boolean,
    private val waitingLink: WaitingLinkKeeper,
    private val onFinished: () -> Unit,
) {
    // A Google or Apple account has chosen its way already, so it starts at the questions.
    private val current = MutableStateFlow(JoinState(step = if (isFinishing) JoinStep.Form else JoinStep.Ways))
    private var usernameJob: Job? = null

    /** What the page draws. */
    val state: StateFlow<JoinState> = current.asStateFlow()

    /** The Google or Apple account that is joining, or null for an email address. */
    val accountEmail: String? get() = if (isFinishing) signUp.signedInEmail() else null

    init {
        loadRules()
    }

    /** "Continue with email". */
    fun openEmailForm() = moveTo(JoinStep.Form)

    /** Back from the questions to the ways. What was typed goes, the password first of all. */
    fun backToWays() {
        usernameJob?.cancel()
        moveTo(JoinStep.Ways)
    }

    /** "Change email": the questions again, with the address in place to put right. */
    fun changeEmail() {
        val sent = current.value.step as? JoinStep.EmailSent ?: return
        if (!current.value.isBusy) waitingLink.forget()
        moveTo(JoinStep.Form, JoinForm(email = sent.email))
    }

    /** Reads the rules; also Try again when they couldn't be read. */
    fun loadRules() {
        current.update { it.copy(rules = ScreenState.Loading) }
        scope.launch {
            when (val answer = readRules()) {
                is DataResult.Failure -> current.update { it.copy(rules = ScreenState.Problem(answer.problem)) }
                is DataResult.Success -> {
                    val rules = answer.value
                    current.update { it.copy(rules = ScreenState.Ready(rules)) }
                    // Said before anything is typed, rather than after a filled form.
                    if (rules.needsAgeCheck && !rules.isAgeCheckLive) {
                        refuse(JoinStep.ClosedCountry(rules.country))
                    }
                }
            }
        }
    }

    /** One field changed: its problem goes, and a new username is checked once typing rests. */
    fun change(field: JoinField, typed: String) {
        if (current.value.isBusy) return
        val form = current.value.form.with(field, typed)
        // The three date boxes share one message, so it goes when any of them changes.
        val birthDateBoxes = setOf(JoinField.Day, JoinField.Month, JoinField.Year)
        val answered = if (field in birthDateBoxes) birthDateBoxes else setOf(field)
        current.update {
            it.copy(form = form, problems = it.problems - answered, message = null, parentAge = parentAgeFor(form))
        }
        if (field == JoinField.Username) checkUsernameSoon(form.username)
    }

    /** Join free. */
    fun submit() {
        val rules = (current.value.rules as? ScreenState.Ready)?.value ?: return
        if (current.value.isBusy) return
        // Step 1: say everything that is missing or wrong at once.
        val form = current.value.form
        val problems = problemsIn(form, today(), isFinishing)
        if (isTooShortForUsername(form.username.trim())) {
            usernameJob?.cancel()
            current.update { it.copy(username = UsernameCheck.Answered(UsernameAnswer.TooShort)) }
        }
        current.update { it.copy(problems = problems, message = null) }
        // Step 2: the age rules, on the phone, so nothing of a refused child is sent.
        val birthDate = form.birthDate(today())
        val refusal = birthDate?.let { refusalFor(it, rules) }
        if (refusal != null) return refuse(refusal)
        if (birthDate == null || current.value.firstProblem != null) return pointAtProblem()
        // Step 3: send.
        val answers = JoinAnswers(
            handle = form.username.trim(),
            birthDate = birthDate,
            termsVersionId = rules.termsVersionId,
            privacyVersionId = rules.privacyVersionId,
            locale = language,
        )
        whileBusy { if (isUsernameFree(answers.handle)) show(send(form, answers), form.email.trim()) }
    }

    /** "Send the link again". */
    fun resendLink() {
        val step = current.value.step as? JoinStep.EmailSent ?: return
        val isWaiting = current.value.canSendAgainAt?.let { now() < it } ?: false
        if (current.value.isBusy || isWaiting) return
        whileBusy {
            when (signUp.resendConfirmation(step.email)) {
                SendEmailResult.Sent -> {
                    waitingLink.linkSent(step.email)
                    current.update { it.copy(message = JoinMessage.SentAgain, canSendAgainAt = now() + waitBetweenEmails) }
                }
                SendEmailResult.TooManyTries -> say(JoinMessage.TooManyTries)
                is SendEmailResult.Failed -> say(JoinMessage.Unreachable)
            }
        }
    }

    /** Cancel on Almost there: the account nobody finished goes. */
    fun cancel() {
        if (!isFinishing || current.value.isBusy) return
        whileBusy {
            when (signUp.cancelWithCompany()) {
                is DataResult.Success -> onFinished()
                is DataResult.Failure -> say(JoinMessage.Unreachable)
            }
        }
    }

    /** Shows [step] with only [form] filled in. */
    private fun moveTo(step: JoinStep, form: JoinForm = JoinForm()) {
        if (current.value.isBusy) return
        current.update { JoinState(rules = it.rules, step = step, form = form) }
    }

    /** Today in Romania, like the database (see romanianDay()). */
    private fun today(): CalendarDay = romanianDay(now())

    /** Asks about a username once typing rests; a newer one replaces the question. */
    private fun checkUsernameSoon(username: String) {
        usernameJob?.cancel()
        if (isTooShortForUsername(username.trim())) {
            // Two letters into typing isn't a mistake yet, so nothing is said until Join free.
            current.update { it.copy(username = UsernameCheck.NotAsked) }
            return
        }
        current.update { it.copy(username = UsernameCheck.Asking) }
        usernameJob = scope.launch {
            delay(usernameRest)
            askAboutUsername(username)
        }
    }

    /** Asks the database about a username and shows the answer. */
    private suspend fun askAboutUsername(username: String) {
        val check = when (val answer = signUp.checkUsername(username)) {
            is DataResult.Success -> UsernameCheck.Answered(answer.value)
            is DataResult.Failure -> UsernameCheck.NoAnswer
        }
        current.update { it.copy(username = check) }
    }

    /** Makes sure the username was checked before sending. An unreachable check lets it through. */
    private suspend fun isUsernameFree(username: String): Boolean {
        if (current.value.username !is UsernameCheck.Answered) {
            usernameJob?.cancel()
            askAboutUsername(username)
        }
        if (current.value.firstProblem == null) return true
        pointAtProblem()
        return false
    }

    /** The age under which a parent approves next, when this date of birth is below it. */
    private fun parentAgeFor(form: JoinForm): Int? {
        val rule = (current.value.rules as? ScreenState.Ready)?.value?.ageRule ?: return null
        val birthDate = form.birthDate(today()) ?: return null
        val outcome = ageRuleOutcome(rule, ageOnDay(birthDate, today()))
        return if (outcome == AgeRuleOutcome.CONSENT_NEEDED) rule.parentalConsentBelow else null
    }

    /** The page for someone the age rules refuse, or null when they may join. */
    private fun refusalFor(birthDate: CalendarDay, rules: JoinRules): JoinStep? {
        // Step 1: under 13 anywhere, and under 18 while joining is for adults.
        when (birthDateOutcome(birthDate, rules.isAdultsOnly, today())) {
            BirthDateOutcome.UNDER_13 -> return JoinStep.Under13
            BirthDateOutcome.ADULTS_ONLY -> return JoinStep.AdultsOnly
            else -> Unit
        }
        // Step 2: this country's own ages.
        val rule = rules.ageRule ?: return null
        return when (ageRuleOutcome(rule, ageOnDay(birthDate, today()))) {
            AgeRuleOutcome.BLOCKED, AgeRuleOutcome.UNDER_MINIMUM -> JoinStep.UnderCountryAge(joiningAge(rule))
            else -> null
        }
    }

    /** Clears every answer and says no; a Google or Apple account that can't join goes too. */
    private fun refuse(step: JoinStep) {
        usernameJob?.cancel()
        current.update { JoinState(rules = it.rules, step = step) }
        // The website drops it in the same moment (src/features/auth/api/socialReturn.ts).
        if (isFinishing) scope.launch { signUp.cancelWithCompany() }
    }

    /** Sends the answers. */
    private suspend fun send(form: JoinForm, answers: JoinAnswers): JoinResult =
        if (isFinishing) signUp.finishWithCompany(answers) else signUp.withPassword(form.email, form.password, answers)

    /** Shows how joining ended. */
    private fun show(result: JoinResult, email: String) {
        when (result) {
            JoinResult.EmailSent -> {
                waitingLink.linkSent(email)
                current.update {
                    JoinState(rules = it.rules, step = JoinStep.EmailSent(email), canSendAgainAt = now() + waitBetweenEmails)
                }
            }
            JoinResult.Joined -> onFinished()
            is JoinResult.RefusedBy -> showRefusal(result.rule)
            JoinResult.ThrowawayEmail -> showProblem(JoinField.Email, JoinProblem.ThrowawayEmail)
            JoinResult.WeakPassword -> showProblem(JoinField.Password, JoinProblem.PasswordTooShort)
            JoinResult.LeakedPassword -> showProblem(JoinField.Password, JoinProblem.PasswordLeaked)
            JoinResult.TooManyTries -> say(JoinMessage.TooManyTries)
            is JoinResult.Failed -> say(JoinMessage.Unreachable)
        }
    }

    /** Shows a rule the database refused by. */
    private fun showRefusal(rule: JoinRule) {
        when (rule) {
            JoinRule.AgeCheckCountry -> {
                val rules = current.value.rules as? ScreenState.Ready
                refuse(JoinStep.ClosedCountry(rules?.value?.country))
            }
            JoinRule.Username -> {
                current.update { it.copy(username = UsernameCheck.Answered(UsernameAnswer.Taken)) }
                pointAtProblem()
            }
            else -> say(JoinMessage.Refused)
        }
    }

    /** Shows one field's problem and moves the focus to it. */
    private fun showProblem(field: JoinField, problem: JoinProblem) {
        current.update { it.copy(problems = it.problems + (field to problem)) }
        pointAtProblem()
    }

    /** Asks the page to move the focus to the first problem. */
    private fun pointAtProblem() = current.update { it.copy(problemRound = it.problemRound + 1) }

    /** Shows one message about the whole form. */
    private fun say(message: JoinMessage) = current.update { it.copy(message = message) }

    /** Runs [work] with the button resting. */
    private fun whileBusy(work: suspend () -> Unit) {
        current.update { it.copy(isBusy = true, message = null) }
        scope.launch {
            try {
                work()
            } finally {
                current.update { it.copy(isBusy = false) }
            }
        }
    }
}
