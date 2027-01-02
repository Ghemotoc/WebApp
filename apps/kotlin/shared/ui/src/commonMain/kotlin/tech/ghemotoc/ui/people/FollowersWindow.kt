/*
 * Who follows the member, newest first; only they can see it (S1-E16-105; the website's
 * FollowersDialog, Q50).
 * Who calls it: the member's own profile page.
 * What it calls next: PeopleListWindow and MyProfileRepository.followers().
 */
package tech.ghemotoc.ui.people

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.getString
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.shownDay
import tech.ghemotoc.ui.forums.ForumPerson
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__followers__empty
import tech.ghemotoc.ui.resources.people__followers__followedOn
import tech.ghemotoc.ui.resources.people__followers__onlyYou
import tech.ghemotoc.ui.resources.people__followers__title
import tech.ghemotoc.ui.stories.metaLine
import kotlin.time.Instant

/** The window. */
@Composable
internal fun FollowersWindow(onClose: () -> Unit) {
    PeopleListWindow(
        key = "followers",
        title = stringResource(Res.string.people__followers__title),
        empty = stringResource(Res.string.people__followers__empty),
        onClose = onClose,
        note = stringResource(Res.string.people__followers__onlyYou),
    ) { backend ->
        backend.myProfile.followers().map { rows ->
            rows.mapNotNull { row ->
                val handle = row.handle ?: return@mapNotNull null
                val since = row.followedAt?.let(Instant::parseOrNull)?.let {
                    getString(Res.string.people__followers__followedOn, shownDay(dayOf(it)))
                }
                ListedPerson(ForumPerson(handle, row.displayName).shownName, handle, metaLine("@$handle", since))
            }
        }
    }
}
