/*
 * The chapters being written on this phone, for as long as the app runs (S1-E16-13).
 * Who calls it: the editor opens a chapter here and leaves it; GhemotocBackend.connect() starts
 * sending what was written without a connection.
 * What it calls next: ChapterSaver, one a chapter.
 *
 * Why not in the editor's own view model: a save must not stop because its screen closed, and two
 * openings of the same chapter must never save against each other.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlin.time.Duration.Companion.seconds

/** How often the app looks for texts still waiting on this phone. */
private val pauseBetweenRounds = 60.seconds

/** Opens chapters and sends the kept ones. */
class WritingDesk internal constructor(
    private val repository: WritingRepository,
    private val kept: KeptDrafts,
    private val session: SessionRepository,
    private val publishing: PublishingRepository,
    private val history: ChapterHistoryRepository,
    private val calls: DatabaseCalls,
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Default),
) {
    private val savers = MutableStateFlow<Map<String, ChapterSaver>>(emptyMap())

    /**
     * Chapters whose kept text needs the writer: another device changed them, or a rule refused
     * them. Trying them every minute would change nothing, so they wait until they are opened.
     */
    private val waitingForWriter = MutableStateFlow<Set<String>>(emptySet())

    private val finished = MutableStateFlow(0)

    /** Goes up each time a chapter is closed and its last save is answered, so lists can read again. */
    val closedChapters: StateFlow<Int> = finished.asStateFlow()

    /** The account on this phone; without one, a text belongs to nobody and is never sent. */
    private val account: String get() = session.accountKey.orEmpty()

    /** The timer beside the text; it goes on from chapter to chapter (S1-E16-82). */
    val timer = WritingTimer()

    /** Opens chapter [code] for writing. Call [leave] when its screen closes. */
    fun open(code: String): ChapterSaver {
        val known = savers.value[code]
        if (known != null && known.join()) return known
        val made = ChapterSaver(code, account, repository, kept, history)
        made.join()
        waitingForWriter.update { it - code }
        savers.update { it + (code to made) }
        scope.launch {
            made.run()
            if (made.needsWriter) waitingForWriter.update { it + code }
            // Only its own entry goes: the chapter may be open again with a new saver.
            savers.update { all -> if (all[code] === made) all - code else all }
            finished.update { it + 1 }
        }
        return made
    }

    /** Publishes the chapter that [saver] writes (S1-E16-14). */
    fun publisher(saver: ChapterSaver): ChapterPublisher = ChapterPublisher(saver.code, saver, publishing)

    /** Changes the layout, the kind and the like of the chapter that [saver] writes (S1-E16-43). */
    fun shaper(saver: ChapterSaver): ChapterShaper = ChapterShaper(saver, repository, calls)

    /** The screen of [saver] closed; what was typed last is still saved. */
    fun leave(saver: ChapterSaver) = saver.leave()

    /** The texts of this account that only this phone has. */
    fun keptDrafts(): List<KeptDraft> = kept.of(account)

    /** Sends what waits on this phone, now and every minute, while someone is signed in. */
    internal fun sendKeptDrafts() {
        scope.launch {
            session.signInState.distinctUntilChanged().collectLatest { state ->
                waitingForWriter.value = emptySet()
                // The next member on this phone starts without somebody else's timer.
                if (state == SignInState.SignedOut) timer.close()
                while (state == SignInState.SignedIn) {
                    // Opening is enough: a saver sends what this phone has and the account lacks.
                    keptDrafts().map { it.place.code }
                        .filterNot { it in savers.value || it in waitingForWriter.value }
                        .forEach { leave(open(it)) }
                    delay(pauseBetweenRounds)
                }
            }
        }
    }
}
