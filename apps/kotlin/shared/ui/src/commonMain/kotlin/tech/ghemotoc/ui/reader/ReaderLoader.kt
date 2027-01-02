/*
 * Loads a chapter and does what the reader asks in it (APPS-HUB-3; the website's useSavedPlace.ts
 * and useChapterRead.ts).
 * Who calls it: ReaderViewModel, one per chapter.
 * What it calls next: PageLoader for loading, ReaderRepository for the calls, StoryPageRepository
 * for the answer to the question in front of a work.
 */
package tech.ghemotoc.ui.reader

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlin.math.roundToInt
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.StoryEditionAnswer
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.comments.CommentCounter
import tech.ghemotoc.ui.comments.CommentRepository
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.notes.NoteCounter
import tech.ghemotoc.ui.passage.PassageSharing
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.story.GateQuestion
import tech.ghemotoc.ui.story.GateStep
import tech.ghemotoc.ui.story.HistoricalAcceptance
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.ThanksOutcome
import tech.ghemotoc.ui.story.VisitAnswers
import tech.ghemotoc.ui.words.WordLookUp

/** A pause this long in the scrolling saves the place, as on the website. */
const val SAVE_AFTER_MILLIS = 3_000L

/** A like that didn't go through. */
enum class ReaderNotice { LikeNotSaved, LikeNotAllowed, ThanksNotSent, ThanksNotActive }

/** The chapters counted since the app opened: opening one twice is one read. */
class ReadChapters {
    private val counted = mutableSetOf<String>()

    /** True the first time a chapter is opened. */
    fun isFirst(chapterId: String): Boolean = counted.add(chapterId)

    companion object {
        /** One for the app. */
        val shared = ReadChapters()
    }
}

/** The chapter's address and the kind of screen it is read on ("phone" or "tablet"). */
data class ReaderAddress(val storySlug: String, val chapterCode: String, val deviceKind: String)

/** One chapter on screen. */
class ReaderLoader(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val address: ReaderAddress,
    private val repository: ReaderRepository,
    private val gates: StoryPageRepository,
    private val readChapters: ReadChapters,
) {
    /** The chapter's loading rules and state. */
    val loader = PageLoader(scope, signInState) { isMember -> open(isMember) }

    private val currentNotice = MutableStateFlow<ReaderNotice?>(null)
    private val currentGateStep = MutableStateFlow(GateStep.Asking)
    private var hasVisitorAnswered = false
    private var isSavingLike = false
    private var isThanking = false
    private var waiting: Job? = null
    private var savedPercent: Int? = null
    private var shownPercent: Int? = null

    /** The line to show, or null. */
    val notice: StateFlow<ReaderNotice?> = currentNotice.asStateFlow()

    /** How far the answer to the question in front of the work has got. */
    val gateStep: StateFlow<GateStep> = currentGateStep.asStateFlow()

    /** The chapter on screen, or null. */
    private val chapter: ReaderContent.Chapter? get() = loader.page as? ReaderContent.Chapter

    /** Reads the chapter, and counts the read once its text is there. */
    private suspend fun open(isMember: Boolean): DataResult<ReaderContent> {
        val answer = repository.chapter(address.storySlug, address.chapterCode, isMember)
        val shown = (answer as? DataResult.Success)?.value as? ReaderContent.Chapter
        val hasText = shown != null && doorOf(shown.answer) == ReaderDoor.OPEN
        if (hasText && isMember && readChapters.isFirst(shown.answer.id)) {
            // A read that couldn't be counted is no reason to trouble the reader.
            scope.launch { repository.recordRead(address.storySlug, address.chapterCode) }
        }
        return answer
    }

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }

    /** Likes the chapter or takes the like back; the button changes once it is saved. */
    fun like(shouldLike: Boolean) {
        if (isSavingLike) return
        isSavingLike = true
        scope.launch {
            when (val answer = repository.setLike(address.storySlug, address.chapterCode, shouldLike)) {
                is DataResult.Success -> loader.change { page ->
                    if (page is ReaderContent.Chapter) page.copy(like = answer.value) else page
                }
                is DataResult.Failure -> {
                    val isRefused = answer.problem == DataProblem.NotAllowed
                    currentNotice.value = if (isRefused) ReaderNotice.LikeNotAllowed else ReaderNotice.LikeNotSaved
                }
            }
            isSavingLike = false
        }
    }

    /**
     * The reader moved through the text. The place is saved when they stop for a moment, so a
     * long scroll is one call.
     */
    /** Thanks the writer, from the end of the last chapter. */
    fun thank() {
        if (isThanking) return
        isThanking = true
        scope.launch {
            when (repository.thank(address.storySlug)) {
                ThanksOutcome.SENT -> loader.change { page ->
                    if (page is ReaderContent.Chapter) page.copy(thanks = Thanks(isSent = true)) else page
                }
                ThanksOutcome.NOT_ACTIVE -> currentNotice.value = ReaderNotice.ThanksNotActive
                ThanksOutcome.FAILED -> currentNotice.value = ReaderNotice.ThanksNotSent
            }
            isThanking = false
        }
    }

    fun movedTo(percent: Double) {
        shownPercent = percent.roundToInt()
        waiting?.cancel()
        waiting = scope.launch {
            delay(SAVE_AFTER_MILLIS)
            savePlace()
        }
    }

    /** The reader is back. After an age check the database sends the text it held back. */
    fun returned() {
        val shown = chapter ?: return
        if (questionFor(shown.answer) == GateQuestion.AGE_CHECK) loader.refreshQuietly()
    }

    /** The screen is going away: the place is saved now, even if the screen closes meanwhile. */
    fun leaving() {
        waiting?.cancel()
        scope.launch { withContext(NonCancellable) { savePlace() } }
    }

    /** Saves the place of a member who has moved since the last save. */
    private suspend fun savePlace() {
        val percent = shownPercent ?: return
        if (chapter?.isMember != true || percent == savedPercent) return
        val answer = repository.savePlace(address.storySlug, address.chapterCode, percent, address.deviceKind)
        if (answer is DataResult.Success) {
            savedPercent = percent
            offerThanks()
        }
    }

    /** What to ask in front of the chapter, or null when its text is there. */
    /** After the place was saved at the story's end, the story may now be on the Finished shelf. */
    private suspend fun offerThanks() {
        val shown = chapter ?: return
        if (shown.thanks != null || !mayThank(shown.answer)) return
        val thanks = repository.thanks(address.storySlug) ?: return
        loader.change { page -> if (page is ReaderContent.Chapter) page.copy(thanks = thanks) else page }
    }

    fun questionFor(answer: ChapterAnswer): GateQuestion? = when {
        doorOf(answer) != ReaderDoor.GATE -> null
        // The visitor's answer went with the call and the text still didn't come: an account opens it.
        hasVisitorAnswered -> GateQuestion.LOG_IN
        answer.matureGate == null || answer.matureGate == "answer" -> GateQuestion.ANSWER
        answer.matureGate == "log_in" -> GateQuestion.LOG_IN
        else -> GateQuestion.AGE_CHECK
    }

    /** Keeps the reader's answer and asks for the text again: the database sends it now. */
    fun answerGate(acceptance: HistoricalAcceptance?) {
        val isMember = chapter?.isMember ?: return
        if (currentGateStep.value == GateStep.Saving) return
        currentGateStep.value = GateStep.Saving
        scope.launch {
            when (gates.answerGate(isMember, acceptance)) {
                is DataResult.Failure -> currentGateStep.value = GateStep.Failed
                is DataResult.Success -> {
                    currentGateStep.value = GateStep.Asking
                    hasVisitorAnswered = !isMember
                    loader.tryAgain()
                }
            }
        }
    }
}

/** Keeps a chapter while the phone turns. */
class ReaderViewModel(backend: GhemotocBackend, address: ReaderAddress) : ViewModel() {
    /** The chapter. */
    val reader = ReaderLoader(
        scope = viewModelScope,
        signInState = backend.session.signInState,
        address = address,
        repository = ReaderRepository(backend.calls),
        gates = StoryPageRepository(backend.calls, VisitAnswers.current),
        readChapters = ReadChapters.shared,
    )

    /** Counts the reading, for the reading days in Library. */
    val minutes = ReadingMinutes(backend.calls)

    /** The number on the chip at the chapter's end. */
    val comments = CommentCounter(
        viewModelScope,
        CommentRepository(backend.calls),
        CommentedChapter(address.storySlug, address.chapterCode),
    )

    /** The numbers beside the paragraphs. */
    val notes = NoteCounter(viewModelScope, backend.calls, CommentedChapter(address.storySlug, address.chapterCode))

    /** Whether the chapter's passages may be shared, and the links to them. */
    val sharing = PassageSharing(viewModelScope, backend.calls, CommentedChapter(address.storySlug, address.chapterCode))

    private val languages = backend.openingLanguages

    /** The reader picked the language of [edition]: the story opens in it from now on (S1-E16-119). */
    fun languagePicked(chapter: ChapterAnswer, edition: StoryEditionAnswer) {
        viewModelScope.launch { languages.choose(chapter.editions, edition.languageCode) }
    }

    private val wordMeanings = backend.wordMeanings
    private var lookUp: WordLookUp? = null

    /** Looks up words of a story in [language], or null when it has no word list (S1-E4-18b). */
    fun lookUpIn(language: String): WordLookUp? {
        val list = wordMeanings.listFor(language) ?: return null
        return lookUp?.takeIf { it.list === list } ?: WordLookUp(viewModelScope, wordMeanings, list).also { lookUp = it }
    }
}
