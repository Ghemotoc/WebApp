/*
 * What a tap changes on Browse: the country of Popular, and whom the member follows (S1-E16-116).
 * Who calls it: BrowseViewModel makes it; BrowseScreen passes the taps on.
 * What it calls next: BrowseRepository.popularIn() and follow_writer(), then PageLoader.change(), so the
 * rest of the page stays where it is.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.runtime.Composable
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStates__headingPart
import tech.ghemotoc.ui.resources.people__follow__failed
import tech.ghemotoc.ui.resources.people__follow__readOnly
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.writer.WriterRepository

/** Why a tap changed nothing. */
enum class BrowseNotice { NotLoaded, FollowNotSaved, FollowNotAllowed }

/** Changes the page on screen. */
class BrowseChanges(
    private val scope: CoroutineScope,
    private val page: PageLoader<BrowseContent>,
    private val backend: GhemotocBackend,
    private val browse: BrowseRepository,
    language: String,
) {
    private val writers = WriterRepository(backend.calls, language)
    private val currentNotice = MutableStateFlow<BrowseNotice?>(null)
    private var picking: Job? = null

    /** The writers whose follow is on its way, so a second tap waits for the first. */
    private val saving = mutableSetOf<String>()

    /** The line to show, or null. */
    val notice: StateFlow<BrowseNotice?> = currentNotice.asStateFlow()

    /** Ranks Popular by [country], or by everyone for null. The covers before stay until the new ones are there. */
    fun pickCountry(country: String?) {
        // The last pick wins.
        picking?.cancel()
        picking = scope.launch {
            val asker = backend.session.signInState.first()
            val answer = browse.popularIn(country, isMember = asker == SignInState.SignedIn)
            // Somebody logged in or out meanwhile: these stories were chosen for the person before.
            if (backend.session.signInState.first() != asker) return@launch
            when (answer) {
                is DataResult.Success -> page.change { it.withPopular(answer.value) }
                is DataResult.Failure -> currentNotice.value = BrowseNotice.NotLoaded
            }
        }
    }

    /** Follows the writer, or stops; the button changes once the database has it. */
    fun follow(handle: String, shouldFollow: Boolean) {
        if (!saving.add(handle)) return
        scope.launch {
            when (val answer = writers.setFollow(handle, shouldFollow)) {
                is DataResult.Success -> page.change { it.copy(writers = it.writers.following(handle, answer.value.following)) }
                is DataResult.Failure -> {
                    val isRefused = answer.problem == DataProblem.NotAllowed
                    currentNotice.value = if (isRefused) BrowseNotice.FollowNotAllowed else BrowseNotice.FollowNotSaved
                }
            }
            saving.remove(handle)
        }
    }

    /** The line was shown. */
    fun noticeShown() {
        currentNotice.value = null
    }
}

/** The line for each notice. */
@Composable
internal fun browseNoticeWords(notice: BrowseNotice?): String? = when (notice) {
    null -> null
    BrowseNotice.NotLoaded -> stringResource(Res.string.appStates__headingPart)
    BrowseNotice.FollowNotSaved -> stringResource(Res.string.people__follow__failed)
    BrowseNotice.FollowNotAllowed -> stringResource(Res.string.people__follow__readOnly)
}
