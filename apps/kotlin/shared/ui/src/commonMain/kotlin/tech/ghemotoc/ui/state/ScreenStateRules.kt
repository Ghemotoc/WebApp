/*
 * The plain rules behind the shared Loading (X39) and Could not load (X40) states (APPS-ANDROID-8).
 * Who calls it: LoadingPlaceholder, CouldNotLoad and ScreenStateContent in this folder.
 * What it calls next: nothing; plain functions, so the JVM tests in :androidApp cover each one.
 *
 * Source: the Android canvas boards X39 and X40 (skills review, 18 Dec 2026) and the website's
 * skeleton screens (Robert, 10 Dec 2026).
 */
package tech.ghemotoc.ui.state

import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState

/**
 * How long a load runs before the grey blocks appear (board X39: "about 0.4 seconds").
 * A quicker load never flashes a skeleton: the content simply appears.
 */
const val LOADING_DELAY_MILLIS: Long = 400L

/** After this many failed tries in a row, Could not load adds Report a bug (board X40). */
const val TRIES_BEFORE_REPORT_BUG: Int = 3

/** The line of words Could not load shows; Unknown shares the server line (one plain message). */
enum class ProblemLine { Offline, SignedOut, NotAllowed, NotFound, Refused, TooMany, ServerError }

/** The line for [problem]. */
fun problemLineFor(problem: DataProblem): ProblemLine =
    when (problem) {
        DataProblem.Offline -> ProblemLine.Offline
        DataProblem.SignedOut -> ProblemLine.SignedOut
        // A pause stops an action, never a page, so a page that meets one says "not allowed".
        DataProblem.NotAllowed, DataProblem.Paused -> ProblemLine.NotAllowed
        // The story and chapter pages have their own sentence for a work that the apps don't show.
        DataProblem.NotFound, DataProblem.NotInTheApp -> ProblemLine.NotFound
        DataProblem.Refused -> ProblemLine.Refused
        DataProblem.TooMany -> ProblemLine.TooMany
        DataProblem.ServerError, DataProblem.Unknown -> ProblemLine.ServerError
    }

/**
 * Whether Try again can help. A missing or closed page stays missing or closed however often
 * it loads, so those two show the reason alone instead of a button that can't work.
 */
fun offersTryAgain(problem: DataProblem): Boolean = when (problem) {
    DataProblem.NotFound, DataProblem.NotInTheApp, DataProblem.NotAllowed, DataProblem.Paused -> false
    else -> true
}

/**
 * Whether Report a bug shows: only after [failedTries] reaches TRIES_BEFORE_REPORT_BUG, and only
 * for failures that may be ours. No connection, a sign-in that ended or too many tries are not bugs,
 * and the line already says what to do about them.
 */
fun offersReportBug(problem: DataProblem, failedTries: Int): Boolean {
    // Step 1: failures the member can fix themselves never ask for a bug report.
    val mayBeOurs = problem == DataProblem.ServerError ||
        problem == DataProblem.Unknown ||
        problem == DataProblem.Refused
    // Step 2: one or two failures happen on any network; three in a row are worth a report.
    return mayBeOurs && failedTries >= TRIES_BEFORE_REPORT_BUG
}

/**
 * The count of failed tries in a row after the screen moved to [state]: a failure adds one, content
 * (or an empty answer) starts again from nought and Loading keeps the count, because Try again
 * passes through Loading on its way to the next answer.
 */
fun nextFailedTries(previous: Int, state: ScreenState<*>): Int =
    when (state) {
        is ScreenState.Problem -> previous + 1
        is ScreenState.Ready, ScreenState.Empty -> 0
        ScreenState.Loading -> previous
    }
