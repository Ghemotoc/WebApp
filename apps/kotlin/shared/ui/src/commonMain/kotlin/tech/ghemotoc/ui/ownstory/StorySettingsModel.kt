/*
 * What Story settings knows and changes (S1-E16-35).
 * Who calls it: StorySettingsScreen and its windows.
 * What it calls next: OwnStoryRepository and ClassRepository, through GhemotocBackend.
 *
 * A choice saves with the tap. Something typed or ticked saves with its button, and its window stays
 * open until the database has it, so nothing that was typed is lost.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlin.time.Clock
import kotlin.time.Duration
import kotlin.time.Duration.Companion.days
import kotlin.time.Instant
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.data.CommentPause
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.KnownTag
import tech.ghemotoc.data.OwnStoryRepository
import tech.ghemotoc.data.StoryDetails
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.classes.ClassChoice
import tech.ghemotoc.ui.classes.ClassRepository
import tech.ghemotoc.ui.classes.StoryClassShare
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.settings.SettingsPageModel

/**
 * What the page shows.
 *
 * @property classShare the class that reads the story, and the ones that could.
 * @property writer the name on the cover.
 */
internal data class StorySettings(
    val details: StoryDetails,
    val classShare: StoryClassShare = StoryClassShare(),
    val age: AgeBand = AgeBand.UNKNOWN,
    val canBeAppOnly: Boolean = false,
    val knownTags: List<KnownTag> = emptyList(),
    val writer: String = "",
    val choices: StoryChoiceLists = StoryChoiceLists(),
)

/** The windows of the page. */
internal enum class SettingWindow {
    Title, Blurb, Cover, Category, Genres, Moods, Tags, SetIn, Status,
    Readers, ReadOn, HiddenIn, SchoolClass,
    Comments, Pause,
    Rating, Labels, Ai,
    Download, Delete,
}

/** Where the button of a window stands. */
internal enum class WindowSaving { NotYet, Busy, Failed }

/** When a pause that starts now ends. */
internal val CommentPause.length: Duration?
    get() = when (this) {
        CommentPause.Off -> null
        CommentPause.Day -> 1.days
        CommentPause.ThreeDays -> 3.days
        CommentPause.Week -> 7.days
    }

/** When new comments open again, or null when they are open at [now]. */
fun StoryDetails.pausedAt(now: Instant): Instant? =
    pausedUntil?.let { Instant.parseOrNull(it) }?.takeIf { it > now }

/** The settings of one of the member's stories. */
internal class StorySettingsModel(private val backend: GhemotocBackend, private val slug: String) : ViewModel() {
    private val stories = backend.ownStories
    private val classes = ClassRepository(backend.calls)
    private val openWindow = MutableStateFlow<SettingWindow?>(null)
    private val stage = MutableStateFlow(WindowSaving.NotYet)
    private val isGone = MutableStateFlow(false)
    private val drafts = mutableMapOf<String, MutableState<*>>()

    /** The settings, and the choices that save with a tap. */
    val page = SettingsPageModel(viewModelScope, backend.session.signInState) { read() }

    /** The window in front of the page, or null. */
    val window: StateFlow<SettingWindow?> = openWindow.asStateFlow()

    /** The button of that window. */
    val saving: StateFlow<WindowSaving> = stage.asStateFlow()

    /** True once the story was deleted here: the page has nothing left to show. */
    val isDeleted: StateFlow<Boolean> = isGone.asStateFlow()

    /** Opens a window. */
    fun open(window: SettingWindow) {
        stage.value = WindowSaving.NotYet
        drafts.clear()
        openWindow.value = window
    }

    /**
     * Something the open window changes and hasn't saved. It lives here and not in the window, because
     * Android builds the window again when the phone turns, and a picked photo is too large for
     * rememberSaveable (S1-E16-56). The next window starts afresh.
     *
     * @param name one for each thing the window keeps.
     * @param first what it is when the window opens.
     */
    @Suppress("UNCHECKED_CAST") // One name always keeps one kind of value.
    fun <T> draft(name: String, first: () -> T): MutableState<T> =
        drafts.getOrPut(name) { mutableStateOf(first()) } as MutableState<T>

    /** Closes the window; what is on its way is still saved. */
    fun close() {
        openWindow.value = null
    }

    /** A choice: it shows at once, and goes back when it doesn't save. */
    fun pick(apply: (StoryDetails) -> StoryDetails, save: suspend OwnStoryRepository.() -> DataResult<Unit>) =
        page.change({ it.copy(details = apply(it.details)) }) { stories.save() }

    /** The button of the open window: it closes once the change is saved. */
    fun save(apply: (StorySettings) -> StorySettings, send: suspend () -> DataResult<Unit>) {
        if (stage.value == WindowSaving.Busy) return
        val window = openWindow.value
        stage.value = WindowSaving.Busy
        viewModelScope.launch {
            val isSaved = send() is DataResult.Success
            stage.value = if (isSaved) WindowSaving.NotYet else WindowSaving.Failed
            if (!isSaved) return@launch
            // It is in the database already, so the page only has to show it.
            page.change(apply) { DataResult.Success(Unit) }
            if (openWindow.value == window) close()
        }
    }

    /** The same for a change of the story itself. */
    fun saveStory(apply: (StoryDetails) -> StoryDetails, send: suspend OwnStoryRepository.() -> DataResult<Unit>) =
        save({ it.copy(details = apply(it.details)) }) { stories.send() }

    /** Pauses new comments from now on, or opens them. */
    fun pause(pause: CommentPause) {
        val until = pause.length?.let { (Clock.System.now() + it).toString() }
        pick({ it.copy(pausedUntil = until) }) { setCommentPause(slug, pause) }
    }

    /** Saves the cover and lets the app forget the old picture. */
    fun saveCover(draft: CoverDraft, storyId: String) = saveStory({ it.copy(cover = draft.look) }) {
        val picture = draft.picked?.file.takeIf { draft.look.style.isPicture }
        setCover(slug, storyId, draft.look, picture).map { if (picture != null) backend.covers.forget(slug) }
    }

    /** Shares the story with a class only, or makes it public with null. */
    fun shareWith(schoolClass: ClassChoice?) = save(
        { it.copy(classShare = it.classShare.copy(isClassOnly = schoolClass != null, schoolClass = schoolClass)) },
    ) { classes.shareStory(slug, schoolClass?.slug) }

    /** Deletes the story; it can come back for 30 days. */
    fun delete(title: String) {
        if (stage.value == WindowSaving.Busy) return
        stage.value = WindowSaving.Busy
        viewModelScope.launch {
            val isSaved = stories.delete(slug, title) is DataResult.Success
            stage.value = if (isSaved) WindowSaving.NotYet else WindowSaving.Failed
            isGone.value = isSaved
        }
    }

    /** The story, and beside it what its windows need. Without that the page still opens. */
    private suspend fun read(): DataResult<StorySettings> = coroutineScope {
        val share = async { (classes.storyShare(slug) as? DataResult.Success)?.value ?: StoryClassShare() }
        val age = async { stories.ageBand() }
        val canBeAppOnly = async { stories.canBeAppOnly() }
        val tags = async { (backend.tags.known() as? DataResult.Success)?.value.orEmpty() }
        val writer = async {
            (backend.myProfile.own() as? DataResult.Success)?.value?.let { coverWriterName(it.handle.orEmpty(), it.shownName) }.orEmpty()
        }
        val genres = async { (backend.genres.all() as? DataResult.Success)?.value.orEmpty() }
        val genreUse = async { stories.genreUse() }
        val moods = async { backend.moods.all() }
        stories.details(slug).map { details ->
            val moodAnswer = moods.await()
            val choices = StoryChoiceLists(
                genres.await(),
                genreUse.await(),
                (moodAnswer as? DataResult.Success)?.value.orEmpty(),
                areMoodsLost = moodAnswer is DataResult.Failure,
            )
            StorySettings(details, share.await(), age.await(), canBeAppOnly.await(), tags.await(), writer.await(), choices)
        }
    }
}
