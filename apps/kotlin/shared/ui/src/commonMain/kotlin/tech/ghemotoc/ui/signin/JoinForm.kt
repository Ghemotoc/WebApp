/*
 * The answers on Join free and what can be wrong with them (APPS-3f; board H01).
 * Who calls it: JoinFlow, and JoinPage for the fields.
 * What it calls next: the date-of-birth rules in :shared:core. The checks match the website's
 * findSignUpProblems() (src/schemas/signUp.ts); the database checks everything again.
 */
package tech.ghemotoc.ui.signin

import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.core.rules.readBirthDate
import tech.ghemotoc.data.UsernameAnswer

/** At least 10 characters (canvas 2.1; also set in supabase/config.toml). */
private const val SHORTEST_PASSWORD = 10

/** The shortest username check_handle() accepts. */
private const val SHORTEST_USERNAME = 3

/** An address as the website's zod check reads it: name, @, domain with a dot. */
private val emailPattern = Regex("^[A-Za-z0-9_'+.-]*[A-Za-z0-9_+-]@([A-Za-z0-9][A-Za-z0-9-]*\\.)+[A-Za-z]{2,}$")

/** The fields, in the order they are drawn, which is also the order a problem gets the focus. */
enum class JoinField { Email, Password, Username, Day, Month, Year }

/** What is wrong with a field; JoinPage holds the words. The username's own check says the rest. */
enum class JoinProblem {
    EmailInvalid,
    ThrowawayEmail,
    PasswordTooShort,
    PasswordLeaked,
    BirthDateMissing,
    BirthDateInvalid,
}

/** What is known about the username typed now. */
sealed interface UsernameCheck {
    /** Nothing typed yet. */
    data object NotAsked : UsernameCheck

    /** The database is being asked. */
    data object Asking : UsernameCheck

    /** The database couldn't be asked; joining checks again. */
    data object NoAnswer : UsernameCheck

    /** @property answer what the database said. */
    data class Answered(val answer: UsernameAnswer) : UsernameCheck
}

/** What was typed. @property month the month's number, "" while none is chosen. */
data class JoinForm(
    val email: String = "",
    val password: String = "",
    val username: String = "",
    val day: String = "",
    val month: String = "",
    val year: String = "",
) {
    /** The form with one field changed. */
    fun with(field: JoinField, typed: String): JoinForm = when (field) {
        JoinField.Email -> copy(email = typed)
        JoinField.Password -> copy(password = typed)
        JoinField.Username -> copy(username = typed)
        JoinField.Day -> copy(day = digits(typed, most = 2))
        JoinField.Month -> copy(month = typed)
        JoinField.Year -> copy(year = digits(typed, most = 4))
    }

    /** The date of birth, or null while the boxes don't make one. */
    fun birthDate(today: CalendarDay): CalendarDay? = readBirthDate(day, month, year, today)

    // Written by hand so a crash report or log can never hold what was typed (rule 12).
    override fun toString(): String = "JoinForm"
}

/** The first [most] digits of what was typed. */
private fun digits(typed: String, most: Int): String = typed.filter { it in '0'..'9' }.take(most)

/** True when the length alone rules a username out, so the database needn't be asked. */
internal fun isTooShortForUsername(username: String): Boolean = username.trim().length < SHORTEST_USERNAME

/**
 * What is wrong with the answers, the username aside.
 *
 * @param isFinishing true when only the username and date of birth are asked.
 * @return a problem for each field that has one; none means the form can be sent.
 */
internal fun problemsIn(form: JoinForm, today: CalendarDay, isFinishing: Boolean): Map<JoinField, JoinProblem> {
    val problems = mutableMapOf<JoinField, JoinProblem>()
    if (!isFinishing) {
        if (!isEmailAddress(form.email.trim())) problems[JoinField.Email] = JoinProblem.EmailInvalid
        if (form.password.length < SHORTEST_PASSWORD) problems[JoinField.Password] = JoinProblem.PasswordTooShort
    }
    // The three boxes share one message; the focus goes to the first empty box.
    val emptyBox = when {
        form.day.isEmpty() -> JoinField.Day
        form.month.isEmpty() -> JoinField.Month
        form.year.isEmpty() -> JoinField.Year
        else -> null
    }
    if (emptyBox != null) {
        problems[emptyBox] = JoinProblem.BirthDateMissing
    } else if (form.birthDate(today) == null) {
        problems[JoinField.Day] = JoinProblem.BirthDateInvalid
    }
    return problems
}

/** Whether [address] looks like an email address; the emailed link is the real check. */
internal fun isEmailAddress(address: String): Boolean =
    emailPattern.matches(address) && !address.startsWith(".") && ".." !in address
