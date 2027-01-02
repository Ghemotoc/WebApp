/*
 * Loads the member's stories for the Write tab and adds chapters to them (S1-E16-13).
 * Who calls it: WriteRoot and StoryChaptersScreen, each with one of its own.
 * What it calls next: WritingRepository, WriteAccessRepository and WritingDesk, through GhemotocBackend.
 */
package tech.ghemotoc.ui.write

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.launch
import tech.ghemotoc.data.ChapterChange
import tech.ghemotoc.data.ChapterChangeAnswer
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DeletedStory
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.data.WritingDays
import tech.ghemotoc.data.WritingOff
import tech.ghemotoc.ui.library.LibraryPageLoader

/**
 * What the tab shows.
 *
 * @property off why this account can't write now, or null when it can.
 * @property stories the member's stories, the one worked on last first.
 * @property deleted the stories that can still come back.
 * @property writingDays this week, or null when it couldn't be read; the page for it then says so.
 */
data class WriteContent(
    val off: WritingOff?,
    val stories: List<MyStory>,
    val deleted: List<DeletedStory> = emptyList(),
    val writingDays: WritingDays? = null,
) {
    /** The draft to go on with: the newest one of any story, or null when nothing is being drafted. */
    val lastDraft: Pair<MyStory, MyChapter>?
        get() = stories.mapNotNull { story -> story.latestDraft?.let { story to it } }.maxByOrNull { it.second.editedAt.orEmpty() }
}

/** Where adding a chapter stands. */
sealed interface NewChapter {
    data object Idle : NewChapter

    /** Being made. */
    data object Making : NewChapter

    /** Made. @property code the chapter to open. */
    data class Made(val code: String) : NewChapter

    data object Failed : NewChapter
}

/** What the page says for a moment after a tap in a chapter's menu. */
sealed interface ChapterNotice {
    /** The link is on the clipboard. */
    data object LinkCopied : ChapterNotice

    /** The list didn't change. @property answer why not. */
    data class Refused(val answer: ChapterChangeAnswer) : ChapterNotice
}

/** The stories of the member, the New chapter button and the menu of a chapter. */
class WriteViewModel(private val backend: GhemotocBackend) : ViewModel() {
    private val adding = MutableStateFlow<NewChapter>(NewChapter.Idle)
    private val said = MutableStateFlow<ChapterNotice?>(null)
    private var changing: Job? = null

    /** Loads the page. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { load() }

    /** The New chapter button. */
    val newChapter: StateFlow<NewChapter> = adding.asStateFlow()

    /** What to say about the last tap in a chapter's menu, or null. */
    val notice: StateFlow<ChapterNotice?> = said.asStateFlow()

    init {
        // A chapter saves for a moment after its screen closed, so the lists wait for that answer.
        viewModelScope.launch { backend.writingDesk.closedChapters.drop(1).collect { loader.reloadAfterChange() } }
        viewModelScope.launch { backend.ownStories.changes.drop(1).collect { loader.reloadAfterChange() } }
    }

    /** Adds an empty chapter after the last one of [storySlug]. */
    fun addChapter(storySlug: String) {
        if (adding.value == NewChapter.Making) return
        adding.value = NewChapter.Making
        viewModelScope.launch {
            adding.value = when (val answer = backend.writing.createChapter(storySlug)) {
                is DataResult.Success -> NewChapter.Made(answer.value)
                is DataResult.Failure -> NewChapter.Failed
            }
        }
    }

    /** The new chapter is open. */
    fun openedNewChapter() {
        adding.value = NewChapter.Idle
    }

    /** Moves, unpublishes or deletes chapter [code]; one change at a time. */
    fun change(code: String, change: ChapterChange) {
        if (changing?.isActive == true) return
        changing = viewModelScope.launch {
            val answer = backend.chapterList.carryOut(code, change)
            if (answer != ChapterChangeAnswer.Done) said.value = ChapterNotice.Refused(answer)
            // Read again after a refusal too: it is often because the list is an old one.
            loader.reloadAfterChange()
        }
    }

    /** The link of a chapter was copied. */
    fun linkCopied() {
        said.value = ChapterNotice.LinkCopied
    }

    /** The line has been shown. */
    fun noticeShown() {
        said.value = null
    }

    /** The stories, the reason and this week, side by side. */
    private suspend fun load(): DataResult<WriteContent> = coroutineScope {
        val off = async { backend.writeAccess.reason() }
        val days = async { backend.writingDays.now() }
        when (val writing = backend.writing.everything()) {
            is DataResult.Success -> DataResult.Success(
                WriteContent(off.await(), writing.value.stories, writing.value.deleted, (days.await() as? DataResult.Success)?.value),
            )
            is DataResult.Failure -> {
                off.cancel()
                days.cancel()
                writing
            }
        }
    }
}
