/*
 * The story a phone's bar and a tablet's menu offer to continue, kept once for the whole app
 * (APPS-HUB-9; S1-E16-18g; S1-E16-48).
 * Who calls it: each system's frame makes one; ContinueBar and ContinueBox draw what it knows.
 * What it calls next: my_discover_cards(), the same answer as Home's Continue reading card, so the
 * two never offer different stories. It leaves out stories the reader may not open.
 */
package tech.ghemotoc.ui.continuing

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.launch
import tech.ghemotoc.core.database.MyDiscoverCardsRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.home.DiscoverCardsAnswer
import tech.ghemotoc.ui.state.PageLoader

/** The reader saves the place as it closes; asked at once, the database could still give the old one. */
private const val TIME_TO_SAVE_THE_PLACE = 1_000L

/**
 * Follows the sign-in state: a visitor has no story to continue, and signing out forgets it at once.
 *
 * @param scope lives as long as the app's frame.
 */
class ContinueReadingKeeper(
    private val scope: CoroutineScope,
    signInState: Flow<SignInState>,
    calls: DatabaseCalls,
) : PageLoader<ContinueReadingAnswer?>(
    scope,
    signInState,
    { isMember ->
        if (isMember) {
            calls.call(MyDiscoverCardsRpc.NAME, null, DiscoverCardsAnswer.serializer()).map { it.continueReading }
        } else {
            DataResult.Success(null)
        }
    },
) {
    /** How long the chapter takes, for the bar. */
    internal val chapterMinutes = ChapterMinutes(calls)

    /** The keeper for the app's one backend. */
    constructor(scope: CoroutineScope, backend: GhemotocBackend) : this(scope, backend.session.signInState, backend.calls)

    /**
     * Asks again when the last try failed, such as an app opened without internet. Home calls it once it
     * has loaded: it leaves its own Continue card to the menu, so the menu must have one.
     */
    fun catchUp() {
        if (state.value is ScreenState.Problem) refreshQuietly()
    }

    /** A chapter was closed: the bar and the box move on to the new place. */
    fun readingEnded() {
        scope.launch {
            delay(TIME_TO_SAVE_THE_PLACE)
            refreshQuietly()
        }
    }
}
