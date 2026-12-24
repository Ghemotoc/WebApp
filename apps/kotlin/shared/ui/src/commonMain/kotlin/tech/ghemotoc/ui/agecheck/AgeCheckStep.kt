/*
 * Which page of the age check to show, from the database's answer (S1-E16-21; the website's
 * src/features/age-check/lib/returnOutcome.ts).
 * Who calls it: AgeCheckFlow, after every answer. What it calls next: nothing.
 */
package tech.ghemotoc.ui.agecheck

import tech.ghemotoc.core.database.AgeCheckResult
import tech.ghemotoc.data.AgeCheck

/** The page of the age check on screen. */
sealed interface AgeCheckStep {
    /** Nothing was checked yet (board H09). */
    data object Ask : AgeCheckStep

    /** Didit's result is on its way. */
    data object Checking : AgeCheckStep

    /** It takes longer than a minute; that is never a failure. @property canStart a new check may start too. */
    data class StillChecking(val canStart: Boolean) : AgeCheckStep

    /** The age is confirmed (board H10). @property isAdult 18 or over, else 13 or over. */
    data class Confirmed(val isAdult: Boolean) : AgeCheckStep

    /** Didit's page was closed before the end. */
    data object NotFinished : AgeCheckStep

    /** No clear result. @property canAskPerson a person can look at it instead. */
    data class Failed(val canAskPerson: Boolean) : AgeCheckStep

    /**
     * A document can settle it.
     * @property refusal why the last document wasn't enough, or null before one was sent.
     * @property isDeletedWithout the account goes when none comes in 14 days.
     */
    data class ProofNeeded(val refusal: String?, val isDeletedWithout: Boolean) : AgeCheckStep

    /** A document was sent; a person looks at it. */
    data object ProofReceived : AgeCheckStep

    /** A person is checking the age. */
    data object WithPerson : AgeCheckStep

    /** No check is needed. */
    data object NothingToDo : AgeCheckStep
}

/**
 * Picks the page.
 *
 * @param hasStarted a check was started since the screen opened, so an old answer doesn't count.
 * @param hasWaited a minute went by without a result.
 */
fun stepFor(check: AgeCheck, hasStarted: Boolean, hasWaited: Boolean): AgeCheckStep = when {
    check.outcome != "ok" -> AgeCheckStep.NothingToDo
    // Step 1: a check on its way wins over the result of an older one.
    check.isChecking -> if (hasWaited) AgeCheckStep.StillChecking(check.canStart) else AgeCheckStep.Checking
    // Step 2: a passed check. "13 or over" may still be asked for "18 or over", in front of a work
    // for adults, so before a new check starts the page offers it.
    check.result == AgeCheckResult.V18_OR_OVER -> AgeCheckStep.Confirmed(isAdult = true)
    check.result == AgeCheckResult.V13_OR_OVER ->
        if (check.canStart && !hasStarted) AgeCheckStep.Ask else AgeCheckStep.Confirmed(isAdult = false)
    // Step 3: a person or a document settles it.
    check.proof?.isWaiting == true -> AgeCheckStep.ProofReceived
    check.proof?.canSend == true -> AgeCheckStep.ProofNeeded(
        refusal = check.manualCheck?.takeIf { it.isRefused }?.reason,
        isDeletedWithout = check.proof?.isDeletedWithout ?: true,
    )
    check.manualCheck?.isOpen == true -> AgeCheckStep.WithPerson
    // Step 4: no result, or nothing done yet.
    check.result == AgeCheckResult.FAILED -> AgeCheckStep.Failed(check.canAskManual)
    hasStarted -> AgeCheckStep.NotFinished
    check.canStart -> AgeCheckStep.Ask
    else -> AgeCheckStep.NothingToDo
}
