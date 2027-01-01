/*
 * The member's shelves in a tablet's menu: the three opened last on this device (S1-E16-57; Robert,
 * 1 January 2027).
 * Who calls it: each system's frame makes one; the iPad's menu and Android's menu draw what it knows.
 * What it calls next: my_reading_lists(), the Library's own read, and DeviceNotes for the order.
 *
 * Only the member's own shelves are here, so the menu shows nobody anything new. The device keeps the
 * shelves' IDs, never their names.
 */
package tech.ghemotoc.ui.menu

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.library.LibraryRepository
import tech.ghemotoc.ui.library.ShelfAnswer
import tech.ghemotoc.ui.platform.DeviceNotes
import tech.ghemotoc.ui.state.PageLoader

/** The most shelves in the menu; the others are in the Library. */
private const val MOST_SHELVES = 3

/** How many opened shelves the device remembers, so a deleted one makes room for an older one. */
private const val REMEMBERED = 10

/** The notes' names; never change them, or every menu forgets its shelves. */
private const val OPENED_NOTE = "menu-shelves-opened"
private const val FOLDED_NOTE = "menu-shelves-folded"

/** One row of the menu. @property id the shelf's ID, as AppRoute.Shelf takes it. */
data class MenuShelf(val id: String, val name: String, val storyCount: Int)

/**
 * Keeps the rows for whoever is signed in; a visitor has none.
 *
 * @param scope lives as long as the app's frame.
 * @param notes remembers on this device which shelves were opened, and that the group is folded.
 */
class MenuShelves(
    scope: CoroutineScope,
    signInState: Flow<SignInState>,
    repository: LibraryRepository,
    private val notes: DeviceNotes,
) {
    private val loader = PageLoader(scope, signInState) { isMember ->
        if (isMember) repository.shelves() else DataResult.Success(emptyList())
    }

    /** The shelves opened on this device, the last one first. */
    private var opened: List<String> = notes.read(OPENED_NOTE)?.lines().orEmpty().filter { it.isNotBlank() }

    /** The IDs in the menu, in the order they stand. */
    private var places: List<String> = emptyList()
    private val currentlyShown = MutableStateFlow<List<MenuShelf>>(emptyList())

    /** The rows, from the top. */
    val shown: StateFlow<List<MenuShelf>> = currentlyShown.asStateFlow()

    /** True while the person keeps the group folded. */
    var isFolded: Boolean by mutableStateOf(notes.read(FOLDED_NOTE) != null)
        private set

    init {
        scope.launch { loader.state.collect { show() } }
    }

    /** Folds the group, or opens it; the device remembers it. */
    fun turnFold() {
        isFolded = !isFolded
        notes.write(FOLDED_NOTE, if (isFolded) "yes" else null)
    }

    /**
     * A shelf is on screen. One that isn't in the menu yet takes the place of the one opened longest
     * ago and stands first. The rows never change places because one of them was pressed.
     */
    fun opened(shelf: ShelfAnswer) {
        if (!shelf.isOwn) return
        opened = (listOf(shelf.id) + opened).distinct().take(REMEMBERED)
        notes.write(OPENED_NOTE, opened.joinToString("\n"))
        if (shelf.id !in places) places = listOf(shelf.id) + places.sortedOutByAge().take(MOST_SHELVES - 1)
        // The page knows the newest name and number.
        loader.change { all -> if (all.any { it.id == shelf.id }) all.map { if (it.id == shelf.id) shelf else it } else listOf(shelf) + all }
        show()
    }

    /** A shelf was deleted or can't be opened any more, so its row goes at once. */
    fun gone(id: String) {
        opened = opened - id
        notes.write(OPENED_NOTE, opened.joinToString("\n").ifEmpty { null })
        loader.change { all -> all.filter { it.id != id } }
    }

    /** Reads the shelves again; a problem leaves the rows as they are. */
    fun refresh() = loader.refreshQuietly()

    /** The Library read every shelf again, so a new name, number or shelf shows here too. */
    fun learn(shelves: List<ShelfAnswer>) = loader.change { shelves }

    /** The places without the one opened longest ago, once the menu is full; the others keep their order. */
    private fun List<String>.sortedOutByAge(): List<String> {
        if (size < MOST_SHELVES) return this
        val oldest = maxBy { id -> opened.indexOf(id).let { if (it < 0) Int.MAX_VALUE else it } }
        return this - oldest
    }

    /** Works out the rows: those in the menu, then those opened before, then the Library's order. */
    private fun show() {
        val all = loader.page.orEmpty().associateBy { it.id }
        places = (places + opened + all.keys).distinct().filter { it in all }.take(MOST_SHELVES)
        currentlyShown.value = places.map { all.getValue(it) }.map { MenuShelf(it.id, it.name, it.storyCount) }
    }
}

/** The menu's shelves, for the pages that open or change one; null on a phone, whose tabs have none. */
val LocalMenuShelves = staticCompositionLocalOf<MenuShelves?> { null }
