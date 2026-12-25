/*
 * Starting a thread: what is written, the draft on this phone and sending it (S1-E16-24; boards
 * F04 to F04c and F09).
 * Who calls it: NewThreadWindow.
 * What it calls next: ForumRepository.startThread(), and DeviceNotes for the draft.
 */
package tech.ghemotoc.ui.forums

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.inbox.read
import tech.ghemotoc.ui.platform.DeviceNotes

/** Where the thread goes. */
sealed interface ThreadPlace {
    /** The address the database knows it by. */
    val forumSlug: String

    /** A forum; the member can still pick another. */
    data class InForum(override val forumSlug: String, val name: String) : ThreadPlace

    /** A space, which stays. @property rules the owner's, for under the field. */
    data class InSpace(override val forumSlug: String, val name: String, val rules: List<String>) : ThreadPlace
}

/**
 * What is typed, as it is kept on the phone.
 *
 * @property account whose draft it is: nobody else who signs in on this phone sees it.
 */
@Serializable
data class ThreadDraft(
    val account: String? = null,
    val forum: String,
    val title: String = "",
    val body: String = "",
) {
    /** True when there is nothing to lose. */
    val isBlank: Boolean get() = title.isBlank() && body.isBlank()
}

/**
 * The draft of a place. A space has its own, so words for a class never land in a public forum.
 *
 * @param account who is signed in.
 */
class ThreadDrafts(private val notes: DeviceNotes, private val account: String?, private val place: ThreadPlace) {
    private val noteName = when (place) {
        is ThreadPlace.InForum -> "new-thread"
        is ThreadPlace.InSpace -> "new-thread-${place.forumSlug}"
    }

    /** The draft of this account, or an empty one for this place. */
    fun read(): ThreadDraft {
        val empty = ThreadDraft(account, place.forumSlug)
        val saved = notes.read(noteName) ?: return empty
        val draft = try {
            DataJson.decodeFromString(ThreadDraft.serializer(), saved)
        } catch (_: SerializationException) {
            // A note this version can't read counts as none.
            return empty
        }
        // The forum the member stands in now wins over the one they left.
        return if (draft.account == account) draft.copy(forum = place.forumSlug) else empty
    }

    /** Keeps [draft]; an empty one, or null, takes the note away. */
    fun keep(draft: ThreadDraft?) =
        notes.write(noteName, draft?.takeUnless { it.isBlank }?.let { DataJson.encodeToString(ThreadDraft.serializer(), it) })
}

/** What a forum asks of a first post. @property wordLimit null without one. */
@Serializable
data class PostingRules(val hint: String? = null, @SerialName("word_limit") val wordLimit: Int? = null)

/**
 * The window's state.
 *
 * @property started the number of the new thread, which the page then opens.
 */
data class NewThreadState(
    val draft: ThreadDraft,
    val forums: List<ForumRow> = emptyList(),
    val hint: String? = null,
    val problems: List<ForumProblem> = emptyList(),
    val isSaving: Boolean = false,
    val started: Long? = null,
) {
    /** What is wrong with [field], or null. */
    fun problemOf(field: ForumField): ForumProblem? = problems.firstOrNull { it.refusal.field == field }
}

/** Writes and sends one thread. */
class NewThreadLoader(
    private val scope: CoroutineScope,
    private val forums: ForumRepository,
    private val drafts: ThreadDrafts,
    private val place: ThreadPlace,
) {
    private val current = MutableStateFlow(NewThreadState(drafts.read()))

    /** What the window draws. */
    val state: StateFlow<NewThreadState> = current.asStateFlow()

    init {
        // A space has its owner's rules instead, and there is no other place to pick.
        if (place is ThreadPlace.InForum) {
            readHint()
            readForums()
        }
    }

    /** The forums to pick from. */
    private fun readForums() {
        scope.launch {
            val rows = (forums.forums() as? DataResult.Success)?.value.orEmpty()
            current.update { it.copy(forums = rows.filterNot { row -> row.isCategory }) }
        }
    }

    /** Another forum, which may ask for something else. */
    fun pickForum(slug: String) {
        change(ForumField.Forum) { it.copy(forum = slug) }
        readHint()
    }

    /** The title as typed. */
    fun title(text: String) = change(ForumField.Title) { it.copy(title = text) }

    /** The first post as typed. */
    fun body(text: String) = change(ForumField.Body) { it.copy(body = text) }

    /** Sends the thread. With a field empty nothing is sent, and each empty field says so. */
    fun post() {
        val draft = current.value.draft
        val missing = listOfNotNull(
            ForumProblem(ForumRefusal.TitleEmpty).takeIf { draft.title.isBlank() },
            ForumProblem(ForumRefusal.BodyEmpty).takeIf { draft.body.isBlank() },
        )
        if (current.value.isSaving) return
        current.update { it.copy(problems = missing, isSaving = missing.isEmpty()) }
        if (missing.isNotEmpty()) return
        scope.launch {
            when (val answer = forums.startThread(draft.forum, draft.title.trim(), draft.body.trim())) {
                is DataResult.Success -> {
                    drafts.keep(null)
                    current.update { it.copy(started = answer.value.number, isSaving = false) }
                }
                is DataResult.Failure -> current.update { it.copy(problems = listOf(forumProblemFor(answer)), isSaving = false) }
            }
        }
    }

    /** What this forum asks for; without an answer the window just has no hint. */
    private fun readHint() {
        val slug = current.value.draft.forum
        current.update { it.copy(hint = null) }
        scope.launch {
            val rules = (forums.postingRules(slug) as? DataResult.Success)?.value
            // The member may have picked another forum in the meantime.
            current.update { if (it.draft.forum == slug) it.copy(hint = rules?.hint) else it }
        }
    }

    /** Changes the draft, keeps it, and forgets what was wrong with [field] and with the sending. */
    private fun change(field: ForumField, edit: (ThreadDraft) -> ThreadDraft) {
        current.update { now ->
            val left = now.problems.filter { it.refusal.field != field && it.refusal.field != ForumField.Form }
            now.copy(draft = edit(now.draft), problems = left)
        }
        drafts.keep(current.value.draft)
    }
}

/** Keeps the window's state while the phone turns. */
class NewThreadViewModel(backend: GhemotocBackend, notes: DeviceNotes, language: String, place: ThreadPlace) : ViewModel() {
    /** What is written. */
    val thread = NewThreadLoader(
        viewModelScope,
        ForumRepository(backend.calls, language),
        ThreadDrafts(notes, backend.session.accountKey, place),
        place,
    )
}
