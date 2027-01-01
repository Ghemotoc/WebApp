/*
 * Answers kept for a few minutes, so scrolling past the same picture asks only once (APPS-PIC-1).
 * Who calls it: CoverRepository and PictureRepository.
 * What it calls next: the question it is given, when it holds no recent answer.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlin.time.Clock
import kotlin.time.Duration
import kotlin.time.Instant

/** The most answers kept; past it the oldest goes. */
private const val MOST_KEPT = 200

/**
 * Keeps answers by key for [keepFor].
 *
 * @param clock the phone's own time: a stopwatch may stand still while the phone sleeps, and an
 *   old address would then look fresh.
 */
internal class RecentAnswers<T : Any>(private val keepFor: Duration, private val clock: Clock) {
    private class Kept<T>(val value: T, val askedAt: Instant)

    private val lock = Mutex()
    private val kept = LinkedHashMap<String, Kept<T>>()

    /**
     * The recent answer for [key], or a new one from [ask]. Only a real answer is kept: a failure
     * or "nothing" is asked again next time.
     */
    suspend fun of(key: String, ask: suspend () -> DataResult<T?>): DataResult<T?> {
        // Step 1: a recent answer. An age below zero means the phone's clock was moved: ask again.
        val recent = lock.withLock { kept[key] }
        val age = recent?.let { clock.now() - it.askedAt }
        if (recent != null && age != null && age >= Duration.ZERO && age < keepFor) {
            return DataResult.Success(recent.value)
        }
        // Step 2: ask, outside the lock, so one slow answer never holds up the others.
        val askedAt = clock.now()
        val answer = ask()
        val value = (answer as? DataResult.Success)?.value
        lock.withLock {
            // Taken out first, so a renewed answer counts as the newest.
            kept.remove(key)
            if (value != null) kept[key] = Kept(value, askedAt)
            if (kept.size > MOST_KEPT) kept.remove(kept.keys.first())
        }
        return answer
    }

    /** Drops the answer for [key], because it has changed. */
    suspend fun forget(key: String) {
        lock.withLock { kept.remove(key) }
    }
}
