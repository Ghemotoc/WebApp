/*
 * What New shelf and Edit shelf remember and do (APPS-LIB-1; boards X19, X20 and X20b).
 * Who calls it: LibraryViewModel and EditShelfViewModel, with their own scopes.
 * What it calls next: LibraryRepository.
 */
package tech.ghemotoc.ui.library

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map

/** The longest name the database takes. */
private const val LONGEST_NAME = 60

/** A name as the database will keep it: one space between words, none around them. */
private fun String.tidied(): String = trim().replace(Regex("\\s+"), " ")

/** The refusal a name would meet anyway, said without asking; null when it may be sent. */
internal fun nameRefusal(name: String): ShelfRefusal? =
    if (name.tidied().length in 1..LONGEST_NAME) null else ShelfRefusal.NameLength

/**
 * New shelf.
 *
 * @property isDone true once the shelf is made and the sheet can close.
 */
data class NewShelfState(
    val name: String = "",
    val refusal: ShelfRefusal? = null,
    val isBusy: Boolean = false,
    val isDone: Boolean = false,
)

/** The New shelf sheet. @param onMade reads the Library again. */
class NewShelfModel(
    private val scope: CoroutineScope,
    private val repository: LibraryRepository,
    private val onMade: () -> Unit,
) {
    private val current = MutableStateFlow(NewShelfState())

    /** What the sheet draws. */
    val state: StateFlow<NewShelfState> = current.asStateFlow()

    /** An empty sheet, each time it opens. */
    fun startAgain() {
        current.value = NewShelfState()
    }

    /** The member types; the problem goes, because it was about the name before. */
    fun typeName(name: String) = current.update { it.copy(name = name, refusal = null) }

    /** Makes the shelf, once at a time. */
    fun create() {
        val form = current.value
        if (form.isBusy || form.isDone) return
        val refusal = nameRefusal(form.name)
        if (refusal != null) {
            current.update { it.copy(refusal = refusal) }
            return
        }
        current.update { it.copy(isBusy = true, refusal = null) }
        scope.launch {
            val answer = repository.createShelf(form.name.tidied())
            current.update { it.copy(isBusy = false, isDone = answer == null, refusal = answer) }
            if (answer == null) onMade()
        }
    }
}

/**
 * What Edit shelf shows.
 *
 * @property mayBePublic true for a member of 18 or over, who picks who sees the shelf (SHELF-18).
 */
data class EditShelfContent(val shelf: ShelfAnswer, val mayBePublic: Boolean)

/**
 * What Edit shelf is doing.
 *
 * @property name the name typed so far, or null while it is the shelf's own.
 * @property isClosed true once the page has nothing left to do.
 */
data class EditShelfState(
    val name: String? = null,
    val refusal: ShelfRefusal? = null,
    val isBusy: Boolean = false,
    val isClosed: Boolean = false,
)

/** The Edit shelf page. @param shelfId which shelf. */
class EditShelfModel(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    private val repository: LibraryRepository,
    private val shelfId: String,
) {
    private val current = MutableStateFlow(EditShelfState())

    /** Loads the shelf with every story on it. */
    val loader = LibraryPageLoader(scope, signInState) {
        repository.shelf(shelfId).map { shelf -> EditShelfContent(shelf, mayBePublic = repository.isAdult()) }
    }

    /** What the page is doing. */
    val state: StateFlow<EditShelfState> = current.asStateFlow()

    /** The member types a name. */
    fun typeName(name: String) = current.update { it.copy(name = name, refusal = null) }

    /** Done: saves a changed name, then closes the page. */
    fun finish() {
        val shelf = loader.content?.shelf ?: return
        val name = current.value.name ?: shelf.name
        if (name.tidied() == shelf.name) {
            current.update { it.copy(isClosed = true) }
            return
        }
        val refusal = nameRefusal(name)
        if (refusal != null) {
            current.update { it.copy(refusal = refusal) }
            return
        }
        save(closes = true) { repository.renameShelf(shelfId, name.tidied()) }
    }

    /** Takes one story off. */
    fun remove(entry: ShelfEntryAnswer) = save(
        onSaved = {
            changeShelf { shelf ->
                val left = shelf.entries.filterNot { it.slug == entry.slug }
                shelf.copy(entries = left, storyCount = (shelf.storyCount - 1).coerceAtLeast(0))
            }
        },
    ) { repository.setOnShelf(shelfId, entry.slug, isOn = false) }

    /** Who sees the shelf: anyone with the link, or only the member. */
    fun setPublic(isPublic: Boolean) {
        if (loader.content?.shelf?.isPublic == isPublic) return
        save(onSaved = { changeShelf { it.copy(isPublic = isPublic) } }) {
            repository.setShelfPublic(shelfId, isPublic)
        }
    }

    /** Deletes the shelf, after the member confirmed. */
    fun delete() = save(closes = true) { repository.deleteShelf(shelfId) }

    /** Changes the shelf on screen. */
    private fun changeShelf(change: (ShelfAnswer) -> ShelfAnswer) =
        loader.update { it.copy(shelf = change(it.shelf)) }

    /** Runs one change at a time and says why when it didn't save. */
    private fun save(closes: Boolean = false, onSaved: () -> Unit = {}, change: suspend () -> ShelfRefusal?) {
        if (current.value.isBusy) return
        current.update { it.copy(isBusy = true, refusal = null) }
        scope.launch {
            val refusal = change()
            if (refusal == null) onSaved()
            current.update { it.copy(isBusy = false, refusal = refusal, isClosed = closes && refusal == null) }
        }
    }
}
