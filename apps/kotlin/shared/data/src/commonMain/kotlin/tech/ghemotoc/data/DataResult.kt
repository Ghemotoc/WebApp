/*
 * The answer every repository gives (APPS-3): the value, or one plain problem.
 * Who calls it: repositories return it; ScreenState turns it into what a screen shows.
 * What it calls next: nothing.
 *
 * Why not exceptions: a screen must design every state (Catalan, 2026; Morgan, 2025), so a
 * failure is part of the return type and the compiler makes each caller handle it (Kotlin in
 * Action, Aigner et al., 2024: model only valid states).
 */
package tech.ghemotoc.data

/** A repository's answer: [Success] with the value, or [Failure] with what went wrong. */
sealed interface DataResult<out T> {
    /** The call worked and returned [value]. */
    data class Success<out T>(val value: T) : DataResult<T>

    /**
     * The call failed; [problem] says why in words a screen can show.
     *
     * @property hint the short code a database function gives with some refusals ("name_taken"),
     *   for a form that says what to fix beside its field; null for every other failure.
     */
    data class Failure(val problem: DataProblem, val hint: String? = null) : DataResult<Nothing>
}

/**
 * Why a call failed, sorted by what the member can do about it.
 * Each value has a matching message on screen; none carries personal data (CLAUDE.md rule 12).
 */
enum class DataProblem {
    /** No connection: try again when online. */
    Offline,

    /** The session ended or never started: sign in again. */
    SignedOut,

    /** Row-level security or the account's state said no (a rating, a block, a pause). */
    NotAllowed,

    /** The story, chapter or person isn't there, or isn't visible to this member. */
    NotFound,

    /** The apps don't show this work (S1-E5-53). The page says only that, never which work or why. */
    NotInTheApp,

    /** The database refused what was sent (a rule, a limit, a duplicate). */
    Refused,

    /** Too many tries in a short time: wait a little. */
    TooMany,

    /** This account may not do this for now (a reporting or commenting pause): it ends by itself. */
    Paused,

    /** The server failed: nothing the member did. */
    ServerError,

    /** Anything else; the screen offers Try again. */
    Unknown,
}

/** Changes the value of a [DataResult.Success] with [transform]; a failure passes through as it is. */
inline fun <T, R> DataResult<T>.map(transform: (T) -> R): DataResult<R> =
    when (this) {
        is DataResult.Success -> DataResult.Success(transform(value))
        is DataResult.Failure -> this
    }

/** Goes on to [next] with the value of a [DataResult.Success]; a failure passes through as it is. */
inline fun <T, R> DataResult<T>.then(next: (T) -> DataResult<R>): DataResult<R> =
    when (this) {
        is DataResult.Success -> next(value)
        is DataResult.Failure -> this
    }
