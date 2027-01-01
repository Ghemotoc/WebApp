/*
 * Publishes the chapter that is open in the editor (S1-E16-14; the website's
 * useChapterPublishing.ts).
 * Who calls it: the Publish screen, once it is drawn; WritingDesk.publisher() makes it.
 * What it calls next: ChapterSaver to put the newest words in the account, then
 * PublishingRepository.
 *
 * The rules, the same as on the website:
 * - before a text goes out it is saved, and nothing goes out while a save waits: readers get
 *   exactly what the writer sees (decided 23 Oct 2026, Q10);
 * - the database checks the account, the text, the time, the last-chapter mark and the 18+ rule.
 * And one more for phones: when an answer is lost on the way, the chapter is read again before
 * anything is called a failure, so a chapter that did go out is never shown as a draft.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlin.time.Duration.Companion.seconds
import kotlin.time.Instant

/** The database keeps moments to the microsecond, so two readings of one moment may differ a little. */
private val sameMoment = 1.seconds

/** One thing a writer can do about who sees a chapter. */
sealed interface PublishStep {
    /** Put it out now. @property asLast it ends the story. @property tellFollowers they get a notification. */
    data class Publish(val asLast: Boolean = false, val tellFollowers: Boolean = true) : PublishStep

    /** Put it out at the moment [at] (momentOf() reads a picked day and time). */
    data class Schedule(val at: Instant, val asLast: Boolean = false, val tellFollowers: Boolean = true) : PublishStep

    /** Switch the last-chapter mark on a chapter that is scheduled or out (CALM-6). */
    data class MarkLast(val isLast: Boolean) : PublishStep

    /** Back to a draft before its time comes. */
    data object CancelSchedule : PublishStep

    /** Readers get the newest words of a chapter that is out. */
    data object Update : PublishStep

    /** Readers can't open it any more. */
    data object Unpublish : PublishStep

    /** True when this step decides which words readers see. */
    val sendsText: Boolean get() = this is Publish || this is Schedule || this == Update
}

/** Why a step didn't happen. Each one has its message in editor.json, publish.problems. */
enum class PublishProblem {
    /** The newest words aren't in the account yet. */
    NotSaved,

    /** Nothing is written. */
    Empty,

    /** The moment has passed, or is more than a year away. */
    BadTime,

    /** This account can't publish now. */
    NotActive,

    /** A translation goes out after its original. */
    OriginalNotPublished,

    /** A later chapter is out or scheduled. */
    NotLast,

    /** An 18+ chapter by a writer under 18 (ADULT-18a). */
    AdultNeeds18,

    /** A recipe or a how-to with a required part still empty, or a step without words. */
    NotFilledIn,

    /** Its fields hold something only a newer app or the website knows. */
    OnTheWebsite,

    /** Anything else: try again. */
    Failed,
}

/** What the Publish screen shows. */
sealed interface PublishingPage {
    /** Being read. */
    data object Loading : PublishingPage

    /** Couldn't be read. */
    data class Problem(val problem: DataProblem) : PublishingPage

    /** Ready. @property isBusy a step is on its way. @property problem why the last step didn't happen. */
    data class Open(
        val chapter: ChapterStanding,
        val isBusy: Boolean = false,
        val problem: PublishProblem? = null,
    ) : PublishingPage
}

/** Publishes chapter [code], whose words [saver] holds. */
class ChapterPublisher internal constructor(
    private val code: String,
    private val saver: ChapterSaver,
    private val repository: PublishingRepository,
) {
    private val current = MutableStateFlow<PublishingPage>(PublishingPage.Loading)

    /** What the screen shows. */
    val page: StateFlow<PublishingPage> = current.asStateFlow()

    /** Reads where the chapter stands. Call it when the screen opens, and for "Try again". */
    suspend fun load() {
        current.value = PublishingPage.Loading
        current.value = when (val answer = repository.standing(code)) {
            is DataResult.Success -> PublishingPage.Open(answer.value)
            is DataResult.Failure -> PublishingPage.Problem(answer.problem)
        }
    }

    /**
     * Carries out [step]. A second press while one is on its way does nothing.
     *
     * @return true when the chapter now stands as the step asked; otherwise [page] says why not.
     */
    suspend fun run(step: PublishStep): Boolean {
        val before = startStep() ?: return false
        val problem = problemBefore(step) ?: problemAfter(step, before)
        updateOpen { it.copy(isBusy = false, problem = problem) }
        return problem == null
    }

    /** Marks the page busy. @return where the chapter stood, or null when a step is already running. */
    private fun startStep(): ChapterStanding? {
        while (true) {
            val now = current.value as? PublishingPage.Open ?: return null
            if (now.isBusy) return null
            if (current.compareAndSet(now, now.copy(isBusy = true, problem = null))) return now.chapter
        }
    }

    /** The checks before a text goes out: saved, complete, and not empty. */
    private suspend fun problemBefore(step: PublishStep): PublishProblem? {
        if (!step.sendsText) return null
        val words = saver.saveAndWait() ?: return problemWithSave()
        val place = (saver.sheet.value as? ChapterSheet.Open)?.place
        if (place?.needsWebsite == true) return PublishProblem.OnTheWebsite
        val draft = place?.let { draftOf(it.layout, words.fields) }
        return when {
            draft != null && (draft.missing.isNotEmpty() || draft.emptySteps.isNotEmpty()) -> PublishProblem.NotFilledIn
            words.body.isBlank() -> PublishProblem.Empty
            else -> null
        }
    }

    /** Why the words didn't reach the account. */
    private fun problemWithSave(): PublishProblem {
        val sheet = saver.sheet.value as? ChapterSheet.Open
        return if (sheet?.save == SaveState.NotActive) PublishProblem.NotActive else PublishProblem.NotSaved
    }

    /** Sends the step, then shows where the chapter stands. */
    private suspend fun problemAfter(step: PublishStep, before: ChapterStanding): PublishProblem? {
        val answer = repository.carryOut(code, step)
        val said = (answer as? DataResult.Success)?.value
        // Read again after every step: the number, the mark and the time come from the account.
        val after = (repository.standing(code) as? DataResult.Success)?.value
        if (after != null) updateOpen { it.copy(chapter = after) }
        if (said == PublishAnswer.Done) {
            if (after == null) updateOpen { it.copy(chapter = before.afterwards(step)) }
            return null
        }
        // No answer, or "it already is": an earlier try may have arrived without telling us.
        val isUnclear = said == null || said == PublishAnswer.WrongState
        if (isUnclear && after != null && after.cameFrom(before, step)) return null
        return problemFor(said)
    }

    /** The message for an answer that isn't Done; null stands for a call that failed. */
    private fun problemFor(answer: PublishAnswer?): PublishProblem = when (answer) {
        PublishAnswer.Empty -> PublishProblem.Empty
        PublishAnswer.BadTime -> PublishProblem.BadTime
        PublishAnswer.NotActive -> PublishProblem.NotActive
        PublishAnswer.OriginalNotPublished -> PublishProblem.OriginalNotPublished
        PublishAnswer.NotLast -> PublishProblem.NotLast
        PublishAnswer.AdultNeeds18 -> PublishProblem.AdultNeeds18
        else -> PublishProblem.Failed
    }

    private fun updateOpen(change: (PublishingPage.Open) -> PublishingPage) =
        current.update { if (it is PublishingPage.Open) change(it) else it }
}

/**
 * Whether this standing is what [step] makes of [before].
 *
 * Update leaves no trace that can be read here, so it never counts: the writer presses it again,
 * which does no harm.
 */
private fun ChapterStanding.cameFrom(before: ChapterStanding, step: PublishStep): Boolean = when (step) {
    is PublishStep.Publish -> stage == ChapterStage.Published && before.stage != ChapterStage.Published
    is PublishStep.Schedule ->
        stage == ChapterStage.Scheduled && scheduledFor != null && (scheduledFor - step.at).absoluteValue < sameMoment
    is PublishStep.MarkLast -> last?.isLast == step.isLast
    PublishStep.CancelSchedule -> before.stage == ChapterStage.Scheduled && stage.isDraft
    PublishStep.Update -> false
    PublishStep.Unpublish -> before.stage == ChapterStage.Published && stage.isDraft
}

/** Not out and not scheduled. */
private val ChapterStage.isDraft: Boolean get() = this == ChapterStage.Draft || this == ChapterStage.Unpublished

/** Where the chapter stands after [step] worked, when it can't be read again. */
private fun ChapterStanding.afterwards(step: PublishStep): ChapterStanding = when (step) {
    is PublishStep.Publish -> copy(stage = ChapterStage.Published, scheduledFor = null)
    is PublishStep.Schedule -> copy(stage = ChapterStage.Scheduled, scheduledFor = step.at)
    is PublishStep.MarkLast -> copy(last = last?.copy(isLast = step.isLast))
    PublishStep.CancelSchedule -> copy(stage = ChapterStage.Draft, scheduledFor = null)
    PublishStep.Update -> this
    PublishStep.Unpublish -> copy(stage = ChapterStage.Unpublished)
}
