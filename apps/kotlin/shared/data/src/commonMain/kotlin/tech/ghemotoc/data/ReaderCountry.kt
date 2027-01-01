/*
 * The signed country of this connection, sent with every question to the database (S1-E16-61), so a story
 * that is closed in some countries opens in the others. The app's twin of src/lib/viewerCountry.ts.
 * Who calls it: GhemotocBackend starts it with the app; RequestHeaders reads it for each request;
 * StoryRepository asks for a fresh one when a chapter came back empty.
 * What it calls next: ConnectionSource, which asks the website. Only the website can see and sign the
 * country, and the database checks the signature and the age in viewer_country().
 *
 * Privacy: it holds a country code and a time only. It stays in memory, never in a file, a log or a count.
 */
package tech.ghemotoc.data

import kotlin.concurrent.Volatile
import kotlin.time.Clock
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.async
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withTimeoutOrNull

private const val MINUTE = 60_000L

/** A country older than this is asked for again, in milliseconds (the website's 20 minutes). */
private const val REFRESH_AFTER = 20 * MINUTE

/** The database refuses a country older than this, so it isn't sent any more. */
private const val TOO_OLD_AFTER = 60 * MINUTE

/** The rest after an ask that brought nothing, so an app without a connection doesn't ask each time. */
private const val REST_AFTER_FAILURE = MINUTE

/** How long a question waits for a country when there is none, so the first page knows it (the website's 400 ms). */
private const val FIRST_WAIT = 400L

/** How long a chapter that came back empty waits for a fresh country (S1-E5-51). */
private const val FRESH_WAIT = 5_000L

/**
 * Keeps the country.
 *
 * @param scope lives as long as the app: an ask goes on when the screen that started it closes.
 * @param now the time in milliseconds. The phone's clock, because a counter can stand still while it sleeps.
 */
internal class ReaderCountry(
    private val source: ConnectionSource,
    private val scope: CoroutineScope,
    private val now: () -> Long = { Clock.System.now().toEpochMilliseconds() },
) {
    private class Signed(val token: String, val askedAt: Long)

    @Volatile private var signed: Signed? = null

    @Volatile private var failedAt: Long? = null

    /** One ask at a time; [oneAtATime] guards it. */
    private var asking: Deferred<Boolean>? = null
    private val oneAtATime = Mutex()

    /** Asks for the first country, so the first page can have it. */
    fun start() {
        scope.launch { ask() }
    }

    /**
     * The country to send now, or null when it isn't known. An old one is renewed on the side, and a
     * missing one is waited for only a moment; the database then goes by the member's own country.
     */
    suspend fun token(): String? {
        val kept = signed?.takeIf { isYounger(it.askedAt, TOO_OLD_AFTER) }
        val isFresh = kept != null && isYounger(kept.askedAt, REFRESH_AFTER)
        val justFailed = failedAt?.let { isYounger(it, REST_AFTER_FAILURE) } == true
        if (isFresh || justFailed) return kept?.token
        val asked = ask()
        if (kept != null) return kept.token
        withTimeoutOrNull(FIRST_WAIT) { asked.await() }
        return signed?.takeIf { isYounger(it.askedAt, TOO_OLD_AFTER) }?.token
    }

    /**
     * Gets a new country for a chapter that came back empty, also when there is one already, because the
     * database may have found it too old.
     *
     * @return true when one came within five seconds, so the chapter is worth asking for again.
     */
    suspend fun fresh(): Boolean = withTimeoutOrNull(FRESH_WAIT) { ask().await() } ?: false

    /** Joins the ask on its way, or starts one. A failed ask keeps the country there was. */
    private suspend fun ask(): Deferred<Boolean> = oneAtATime.withLock {
        asking?.takeIf { it.isActive } ?: scope.async {
            val askedAt = now()
            val token = source.read().token
            if (token == null) failedAt = now() else signed = Signed(token, askedAt)
            if (token != null) failedAt = null
            token != null
        }.also { asking = it }
    }

    /** True when [time] is less than [milliseconds] ago. A clock that was turned back counts as old. */
    private fun isYounger(time: Long, milliseconds: Long): Boolean = now() - time in 0 until milliseconds
}
