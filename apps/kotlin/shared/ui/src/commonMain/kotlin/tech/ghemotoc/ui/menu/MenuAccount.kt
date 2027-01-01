/*
 * The member's name and circle at the foot of a tablet's menu (S1-E16-53).
 * Who calls it: each system's frame makes one.
 * What it calls next: the member's own profile row, as Settings does.
 */
package tech.ghemotoc.ui.menu

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MyProfileRepository
import tech.ghemotoc.data.OwnProfile
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.state.PageLoader

/**
 * Follows the sign-in state: a visitor has no name, and signing out forgets the last one at once.
 *
 * @param scope lives as long as the app's frame.
 */
class MenuAccount(
    scope: CoroutineScope,
    signInState: Flow<SignInState>,
    repository: MyProfileRepository,
) : PageLoader<OwnProfile?>(
    scope,
    signInState,
    { isMember -> if (isMember) repository.own() else DataResult.Success(null) },
)
