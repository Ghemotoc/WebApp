/*
 * What Together shows: what is new for the member, the forums and their spaces (S1-E16-24; boards
 * F01 and F01b).
 * Who calls it: TogetherViewModel.
 * What it calls next: ForumRepository and SpaceRepository, side by side.
 */
package tech.ghemotoc.ui.forums

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.spaces.SpaceRepository
import tech.ghemotoc.ui.state.PageLoader

/** The page. @property joined the member's spaces, their classes too; empty for a visitor. */
data class TogetherContent(
    val newForYou: List<NewThreadAnswer>,
    val forums: List<ForumRow>,
    val joined: List<SpaceAnswer>,
)

/** How many threads with new posts the page shows. */
private const val NEW_THREADS = 5

/**
 * Reads the three parts at once. Without the forums there is no page; what is new and the spaces
 * are only left out when they don't come, and the next visit asks again.
 */
suspend fun readTogether(forums: ForumRepository, spaces: SpaceRepository, isMember: Boolean): DataResult<TogetherContent> =
    coroutineScope {
        val new = async { if (isMember) forums.newForYou(NEW_THREADS) else null }
        val joined = async { if (isMember) spaces.joined() else null }
        forums.forums().map { rows ->
            TogetherContent(
                newForYou = (new.await() as? DataResult.Success)?.value.orEmpty(),
                // A category only groups forums, so it isn't a row.
                forums = rows.filterNot { it.isCategory },
                joined = (joined.await() as? DataResult.Success)?.value.orEmpty(),
            )
        }
    }

/** Keeps the page while a forum is open on top or the phone turns. */
class TogetherViewModel(backend: GhemotocBackend, language: String) : ViewModel() {
    /** The page's loading rules and state. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { isMember ->
        readTogether(ForumRepository(backend.calls, language), SpaceRepository(backend.calls), isMember)
    }
}
