/*
 * When Home loads and what it keeps on screen meanwhile (APPS-HUB-1).
 * Who calls it: HomeViewModel, with its own scope, so leaving the app's Home stops the calls.
 * What it calls next: PageLoader for the rules every page shares, HomeRepository for the lists.
 */
package tech.ghemotoc.ui.home

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/**
 * Loads Home and follows the sign-in state.
 *
 * @param scope runs the calls; cancelling it stops them.
 * @param signInState from SessionRepository.
 * @param repository reads the lists.
 * @param interfaceLanguage the app's language.
 */
class HomeLoader(
    scope: CoroutineScope,
    signInState: Flow<SignInState>,
    repository: HomeRepository,
    interfaceLanguage: String,
) : PageLoader<HomeContent>(
    scope,
    signInState,
    { isMember ->
        if (isMember) repository.memberHome(interfaceLanguage) else repository.visitorHome(interfaceLanguage)
    },
)
