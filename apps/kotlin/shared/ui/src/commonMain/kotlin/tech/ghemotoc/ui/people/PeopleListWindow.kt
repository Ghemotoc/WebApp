/*
 * A window that lists people, each a row that opens their page (S1-E16-105): the member's own
 * followers, and the members of a space.
 * Who calls it: FollowersWindow and MembersWindow.
 * What it calls next: LibraryPageLoader for the answer, then PersonRow.
 */
package tech.ghemotoc.ui.people

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries

/** One row. @property handle null for a person whose page can't be opened. */
internal data class ListedPerson(val name: String, val handle: String?, val line: String)

/** Keeps the answer while the phone turns. */
internal class PeopleListViewModel(backend: GhemotocBackend, read: suspend () -> DataResult<List<ListedPerson>>) : ViewModel() {
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { read() }
}

/**
 * The window.
 *
 * @param key names the list, so two lists never share an answer.
 * @param title what the window and the screen reader's "Loading …" call it.
 * @param empty what to say when nobody is in the list.
 * @param note a line above the rows, or null.
 * @param read asks the database, which decides who may have the list.
 */
@Composable
internal fun PeopleListWindow(
    key: String,
    title: String,
    empty: String,
    onClose: () -> Unit,
    note: String? = null,
    read: suspend (GhemotocBackend) -> DataResult<List<ListedPerson>>,
) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = key) { PeopleListViewModel(backend) { read(backend) } }.loader
    val state by loader.state.collectAsStateWithLifecycle()
    WindowPage(title, onClose) {
        if (note != null) HintLine(note)
        val failedTries = rememberFailedTries(state)
        when (val shown = state) {
            is ScreenState.Loading -> LoadingPlaceholder(title) { RowsSkeleton() }
            is ScreenState.Problem -> CouldNotLoad(shown.problem, failedTries, loader::tryAgain, wholePage = false)
            ScreenState.Empty -> CenteredHint(empty)
            is ScreenState.Ready -> PeopleRows(shown.value, empty, onClose)
        }
    }
}

/** The rows, or the empty line. */
@Composable
private fun ColumnScope.PeopleRows(people: List<ListedPerson>, empty: String, onClose: () -> Unit) {
    val navigator = LocalAppNavigator.current
    if (people.isEmpty()) {
        CenteredHint(empty)
        return
    }
    Column {
        people.forEachIndexed { index, person ->
            val open = person.handle?.let { handle ->
                {
                    onClose()
                    navigator.open(AppRoute.Writer(handle))
                }
            }
            CompositionLocalProvider(LocalHasLineUnder provides (index < people.lastIndex)) {
                PersonRow(person.name, person.handle.orEmpty(), person.line, open)
            }
        }
    }
}
