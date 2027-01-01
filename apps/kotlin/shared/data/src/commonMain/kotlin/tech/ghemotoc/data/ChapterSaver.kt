/*
 * Saves one chapter by itself while it is being written (S1-E16-13; the website's useAutosave.ts,
 * useDeviceKeep.ts and ADR 0005).
 * Who calls it: WritingDesk makes it; the editor types into it.
 * What it calls next: WritingRepository for the account, KeptDrafts for this phone,
 * ChapterHistoryRepository to bring an earlier version back.
 *
 * The rules, the same as on the website:
 * - half a second after the typing stops, the text goes to this phone and then to the account;
 * - one save at a time; what is typed meanwhile goes with the next one;
 * - without a connection the text stays on this phone and is tried again every ten seconds;
 * - every save names the version it was written on. When another device saved a newer one, nothing
 *   is overwritten and saving stops until the writer picks one of the two texts;
 * - the text that isn't picked goes to the chapter's History first (S1-E3-16). If that fails, both
 *   texts stay;
 * - an earlier version comes back only once the words on screen are in the account, where the
 *   database keeps them as a version of their own (S1-E16-40);
 * - a recipe or a how-to is saved in two steps, its text and then its fields (S1-E16-44). When only
 *   the first arrives, the next try sends the second.
 */
package tech.ghemotoc.data

import kotlin.concurrent.Volatile
import kotlin.time.Duration.Companion.milliseconds
import kotlin.time.Duration.Companion.seconds
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.withTimeoutOrNull

/** How long the typing must stop before a save. */
private val pauseBeforeSave = 500.milliseconds

/** How long to wait before trying a failed save again. */
private val pauseBeforeRetry = 10.seconds

/** How long a writer who presses Publish waits for the save before it counts as not saved. */
private val longestWaitForSave = 30.seconds

/** True while the text waits for a connection or a server that works. */
private val SaveState.isWaitingToRetry: Boolean get() = this == SaveState.OnDevice || this == SaveState.Retrying

/** Why the saver woke up. */
private enum class Call {
    /** Something was typed: wait for a pause. */
    Typed,

    /** Save at once: the app goes to the background, or the screen closed. */
    Now,
}

/** Which of two texts the writer picked after a conflict. */
private enum class Pick { This, Other }

/** An earlier version to bring back, and whoever waits to hear how it went. */
private class RestoreRequest(val version: ChapterVersion, val title: String, val answer: CompletableDeferred<RestoreAnswer>)

/** Who has the chapter open, and whether the saver has stopped for good. */
private data class Users(val count: Int = 0, val hasEnded: Boolean = false)

/**
 * One chapter being written.
 *
 * @param code the chapter.
 * @param account who writes (SessionRepository.accountKey).
 */
class ChapterSaver internal constructor(
    internal val code: String,
    private val account: String,
    private val repository: WritingRepository,
    private val kept: KeptDrafts,
    private val history: ChapterHistoryRepository,
) {
    private val current = MutableStateFlow<ChapterSheet>(ChapterSheet.Loading)
    private val users = MutableStateFlow(Users())
    private val calls = Channel<Call>(Channel.UNLIMITED)

    /** The version the words were written on. Read from the screen's thread too, like [inAccount]. */
    @Volatile
    private var version = 0

    /** What the account holds, as far as this phone knows; null when it couldn't be read. */
    @Volatile
    private var inAccount: ChapterWords? = null

    /** The writer's pick, until it is applied. Set from the screen's thread. */
    @Volatile
    private var picked: Pick? = null

    /** The version to bring back, until it is done. Set from the screen's thread. */
    @Volatile
    private var toRestore: RestoreRequest? = null

    /** What was sent last, for telling our own lost answer from another device's save. */
    private var lastSent: ChapterWords? = null

    /** What the editor shows. */
    val sheet: StateFlow<ChapterSheet> = current.asStateFlow()

    /** True when only the writer can get the text into the account; a new try alone changes nothing. */
    internal val needsWriter: Boolean
        get() = when (val sheet = current.value) {
            is ChapterSheet.Problem -> sheet.problem == DataProblem.NotFound
            is ChapterSheet.Open -> sheet.save.needsWriter
            ChapterSheet.Loading -> false
        }

    private val open: ChapterSheet.Open? get() = current.value as? ChapterSheet.Open

    /** The writer changed the title or the text. */
    fun type(change: (ChapterWords) -> ChapterWords) {
        updateOpen { sheet ->
            val isPaused = sheet.save is SaveState.Conflict || sheet.save == SaveState.Gone
            // A conflict stays on screen until the writer picks a text; typing goes on meanwhile.
            sheet.copy(words = change(sheet.words), save = if (isPaused) sheet.save else SaveState.Unsaved, broughtBack = null)
        }
        calls.trySend(Call.Typed)
    }

    /**
     * The writer changed something about the chapter besides its words (ChapterShaper).
     */
    internal fun changePlace(change: (ChapterPlace) -> ChapterPlace) = updateOpen { it.copy(place = change(it.place)) }

    /**
     * The chapter has another layout in the account: its words are read afresh on the page.
     * @param stored what the account keeps in the fields of that layout.
     */
    internal fun startLayout(layout: String, stored: StoredFields) {
        inAccount = inAccount?.copy(fields = stored.fields)
        updateOpen { sheet ->
            val place = sheet.place.copy(layout = layout, needsWebsite = !stored.isReadable)
            sheet.copy(place = place, words = sheet.words.copy(fields = stored.fields), edition = sheet.edition + 1)
        }
    }

    /** Saves without waiting: the app is going to the background and may be stopped there. */
    fun saveNow() {
        keepOnDevice()
        calls.trySend(Call.Now)
    }

    /**
     * Saves what is on screen and waits until it is in the account (S1-E16-14: before publishing).
     *
     * @return the words the account holds now, or null when they couldn't be saved: no connection,
     *   two texts to choose from, a rule. [sheet] says which.
     */
    suspend fun saveAndWait(): ChapterWords? {
        // A save that waits for a connection is tried now, so its old "not saved" isn't the answer.
        // So is one the account couldn't make: the member may have accepted the new terms since.
        updateOpen { if (it.save.isWaitingToRetry || it.save == SaveState.NotActive) it.copy(save = SaveState.Unsaved) else it }
        saveNow()
        val sheet = withTimeoutOrNull(longestWaitForSave) { current.first { it.hasSettled } }
        return (sheet as? ChapterSheet.Open)?.takeIf { it.save.isSafe }?.words?.asStored()
    }

    /**
     * Brings an earlier version back as the draft. Readers see it only after Publish.
     *
     * @param earlier which one.
     * @param title its title; the database sends back only the text.
     */
    suspend fun restore(earlier: ChapterVersion, title: String): RestoreAnswer {
        val request = RestoreRequest(earlier, title, CompletableDeferred())
        toRestore = request
        saveNow()
        // Without an answer the page stays as it is, and the writer can press again.
        return withTimeoutOrNull(longestWaitForSave) { request.answer.await() } ?: RestoreAnswer.Failed.also { toRestore = null }
    }

    /** True when no save is waiting or on its way. */
    private val ChapterSheet.hasSettled: Boolean
        get() = this is ChapterSheet.Problem ||
            (this is ChapterSheet.Open && save != SaveState.Unsaved && save != SaveState.Saving)

    /** True when the words on screen are the ones in the account. */
    private val SaveState.isSafe: Boolean get() = this == SaveState.Idle || this == SaveState.Saved

    /** Reads the chapter again after it couldn't be opened, or the other text after a conflict. */
    fun tryAgain() {
        if (current.value is ChapterSheet.Problem) current.value = ChapterSheet.Loading
        calls.trySend(Call.Now)
    }

    /** Conflict: this phone's text goes on, once the other device's is safe in History. */
    fun keepThisText() = pick(Pick.This)

    /** Conflict: the other device's text goes on, once this phone's is safe in History. */
    fun keepOtherText() = pick(Pick.Other)

    /** Remembers what the writer picked; the saver's own loop does the rest. */
    private fun pick(text: Pick) {
        val conflict = open?.save as? SaveState.Conflict ?: return
        if (conflict.other == null || conflict.choice == VersionChoice.Keeping) return
        picked = text
        say(conflict.copy(choice = VersionChoice.Keeping))
        calls.trySend(Call.Now)
    }

    /** One more screen uses this saver. @return false when it has stopped and a new one is needed. */
    internal fun join(): Boolean {
        while (true) {
            val now = users.value
            if (now.hasEnded) return false
            if (users.compareAndSet(now, now.copy(count = now.count + 1))) return true
        }
    }

    /** A screen closed: what was typed last is saved, then the saver stops. */
    internal fun leave() {
        users.update { it.copy(count = it.count - 1) }
        saveNow()
    }

    /** Loads the chapter and saves it until nobody has it open. */
    internal suspend fun run() {
        load()
        while (!canEnd()) {
            waitForWork()
            if (current.value == ChapterSheet.Loading) load() else save()
            restoreRequested()
        }
    }

    /** True once nobody has it open and nothing waits to be done. */
    private fun canEnd(): Boolean {
        val now = users.value
        if (now.count > 0 || !calls.isEmpty) return now.hasEnded
        return users.compareAndSet(now, now.copy(hasEnded = true))
    }

    /** Returns when there is something to save: a pause after typing, Save now, or time to retry. */
    private suspend fun waitForWork() {
        val isRetrying = open?.save?.isWaitingToRetry == true
        val first = if (isRetrying) withTimeoutOrNull(pauseBeforeRetry) { calls.receive() } else calls.receive()
        var call = first
        while (call == Call.Typed) call = withTimeoutOrNull(pauseBeforeSave) { calls.receive() }
    }

    /** Opens the chapter from the account, with this phone's own text when it is newer. */
    private suspend fun load() {
        val mine = kept.read(account, code)
        when (val answer = repository.chapter(code)) {
            is DataResult.Success -> openWith(answer.value, mine)
            is DataResult.Failure -> openWithout(answer.problem, mine)
        }
    }

    /** The account answered with [saved]; [mine] is this phone's text, if there is one. */
    private suspend fun openWith(saved: SavedChapter, mine: KeptDraft?) {
        version = saved.version
        inAccount = saved.words
        val isWaiting = mine != null && mine.words.asStored() != saved.words.asStored()
        if (mine == null || !isWaiting) {
            kept.forget(code)
            current.value = ChapterSheet.Open(saved.place, saved.words)
            return
        }
        // Written on an older version than the account has: another device saved in between.
        val isBehind = mine.baseVersion != saved.version
        val save = if (isBehind) SaveState.Conflict(saved) else SaveState.Unsaved
        current.value = ChapterSheet.Open(saved.place, mine.words, save)
        if (!isBehind) save()
    }

    /** The account couldn't be read: this phone's text opens instead, when it has one. */
    private fun openWithout(problem: DataProblem, mine: KeptDraft?) {
        if (mine == null || problem == DataProblem.NotFound) {
            current.value = ChapterSheet.Problem(problem)
            return
        }
        version = mine.baseVersion
        inAccount = null
        current.value = ChapterSheet.Open(mine.place, mine.words, SaveState.OnDevice)
    }

    /** Puts the text on this phone when the account doesn't have it. */
    private fun keepOnDevice() {
        val sheet = open ?: return
        if (sheet.words.asStored() == inAccount?.asStored() || sheet.save == SaveState.Gone) return
        kept.keep(KeptDraft(account, sheet.place, sheet.words, version))
    }

    /** One try at saving what is on screen. */
    private suspend fun save() {
        val sheet = open ?: return
        val stored = sheet.words.asStored()
        if (sheet.save == SaveState.Gone) return
        if (sheet.save is SaveState.Conflict) return settleConflict(sheet, sheet.save)
        // Typed and taken back: nothing to send.
        if (stored == inAccount?.asStored()) {
            kept.forget(code)
            if (sheet.save != SaveState.Idle) say(SaveState.Saved)
            return
        }
        // This phone first, so the text survives whatever happens to the call.
        keepOnDevice()
        val problem = textProblemIn(stored)
        if (problem != null) return say(SaveState.Invalid(problem))
        say(SaveState.Saving)
        send(stored)
    }

    /** Two texts: reads the other one, or carries out the writer's pick. */
    private suspend fun settleConflict(sheet: ChapterSheet.Open, conflict: SaveState.Conflict) {
        // This phone first, so its text survives whatever happens to the calls.
        keepOnDevice()
        val other = conflict.other ?: return readOther()
        val text = picked ?: return
        picked = null
        // Step 1: the text that loses goes to History; the account's own one is there already.
        val mine = sheet.words.asStored()
        val isSafe = repository.keepUnpicked(code, unpicked = if (text == Pick.Other) mine else null)
        // Step 2: not safe, or typed on meanwhile: both texts stay and the writer is told.
        val hasChanged = text == Pick.Other && open?.words?.asStored() != mine
        if (!isSafe || hasChanged) return say(conflict.copy(choice = VersionChoice.Failed))
        // Step 3: the pick goes on from the other device's version.
        version = other.version
        inAccount = other.words
        if (text == Pick.This) {
            updateOpen { it.copy(save = SaveState.Unsaved).inLayoutOf(other) }
            calls.send(Call.Now)
        } else {
            kept.forget(code)
            updateOpen { ChapterSheet.Open(other.place, other.words, SaveState.Saved, it.edition + 1) }
        }
    }

    /** This device's text in the layout the other device gave the chapter, when that is another one. */
    private fun ChapterSheet.Open.inLayoutOf(other: SavedChapter): ChapterSheet.Open {
        if (place.layout == other.place.layout) return this
        return copy(place = other.place, words = words.copy(fields = other.words.fields), edition = edition + 1)
    }

    /** Brings the asked version back, now that the words on screen had their turn to be saved. */
    private suspend fun restoreRequested() {
        val request = toRestore ?: return
        toRestore = null
        request.answer.complete(bringBack(request))
    }

    /** Asks the database, and puts the answer on the page. */
    private suspend fun bringBack(request: RestoreRequest): RestoreAnswer {
        val before = open ?: return RestoreAnswer.NotSaved
        if (before.save is SaveState.Conflict) return RestoreAnswer.Conflict
        if (before.words.asStored() != inAccount?.asStored()) return RestoreAnswer.NotSaved
        val answer = history.restore(request.version.id, version, before.place.layout)
        if (answer !is RestoreAnswer.Restored) return answer
        version = answer.version
        val words = ChapterWords(request.title, answer.body, answer.fields)
        inAccount = words
        kept.forget(code)
        updateOpen { it.copy(words = words, save = SaveState.Saved, edition = it.edition + 1, broughtBack = request.version.createdAt) }
        return answer
    }

    /** Sends [stored] and says what became of it. */
    private suspend fun send(stored: ChapterWords) {
        lastSent = stored
        // Step 1: the title and the text, unless the account has them and only the fields are new.
        if (!stored.hasTextOf(inAccount?.asStored())) {
            if (!hasGone(repository.saveDraft(code, stored, version))) return
            inAccount = stored.copy(fields = inAccount?.fields)
            // This phone's copy moves on to the new version, should the next step not get through.
            keepOnDevice()
        }
        // Step 2: the fields of a recipe or a how-to.
        val fields = stored.fields
        if (fields != null && fields != inAccount?.asStored()?.fields) {
            if (!hasGone(repository.saveFields(code, fields, version))) return
        }
        saved(stored)
    }

    /** True when the account took this step of the save; otherwise the page says why not. */
    private suspend fun hasGone(answer: DataResult<SaveAnswer>): Boolean {
        when (answer) {
            is DataResult.Failure -> say(stateAfter(answer.problem))
            is DataResult.Success -> when (val outcome = answer.value) {
                is SaveAnswer.Saved -> version = outcome.version
                is SaveAnswer.Conflict -> readOther()
                SaveAnswer.NotActive -> say(SaveState.NotActive)
                SaveAnswer.Gone -> say(SaveState.Gone)
            }
        }
        return (answer as? DataResult.Success)?.value is SaveAnswer.Saved
    }

    /** What the editor says after a call that failed. */
    private fun stateAfter(problem: DataProblem): SaveState = when (problem) {
        // Signed out counts too: the text waits here until the writer logs in again.
        DataProblem.Offline, DataProblem.SignedOut, DataProblem.NotAllowed -> SaveState.OnDevice
        DataProblem.Refused -> SaveState.Invalid(TextProblem.Refused)
        else -> SaveState.Retrying
    }

    /** The account holds [stored]; what was typed meanwhile still has to go. */
    private suspend fun saved(stored: ChapterWords) {
        inAccount = stored
        val isBehind = open?.words?.asStored() != stored
        if (isBehind) {
            say(SaveState.Unsaved)
            keepOnDevice()
            calls.send(Call.Typed)
        } else {
            kept.forget(code)
            say(SaveState.Saved)
        }
    }

    /** Reads the newer text of a conflict. */
    private suspend fun readOther() {
        val mine = lastSent
        val other = (repository.chapter(code) as? DataResult.Success)?.value ?: return say(SaveState.Conflict(null))
        val theirs = other.words.asStored()
        // Not another device's text but this phone's own: it arrived and only its answer was lost.
        val isMine = theirs == mine
        // The same for a recipe whose text arrived before its fields could be sent.
        val isHalfMine = mine?.hasTextOf(theirs) == true && mine.fields != null && theirs.fields == inAccount?.asStored()?.fields
        if (!isMine && !isHalfMine) return say(SaveState.Conflict(other))
        version = other.version
        if (isMine) return saved(theirs)
        inAccount = theirs
        say(SaveState.Unsaved)
        calls.send(Call.Now)
    }

    /**
     * Changes what the editor says about the save. Words typed since stay, and so does "not saved
     * yet" while they wait for the next save.
     */
    private fun say(state: SaveState) = updateOpen { it.copy(save = state) }

    private fun updateOpen(change: (ChapterSheet.Open) -> ChapterSheet) =
        current.update { if (it is ChapterSheet.Open) change(it) else it }
}
