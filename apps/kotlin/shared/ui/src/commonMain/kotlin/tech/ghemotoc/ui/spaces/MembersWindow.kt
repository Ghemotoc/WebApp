/*
 * The members of a space as a list, for the owner and whoever looks after the members
 * (S1-E16-105; the website's SpaceMembersList, which also changes them).
 * Who calls it: SpaceWindows.
 * What it calls next: PeopleListWindow and SpaceRepository.members().
 */
package tech.ghemotoc.ui.spaces

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.getString
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.shownDay
import tech.ghemotoc.ui.people.ListedPerson
import tech.ghemotoc.ui.people.PeopleListWindow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.spaces__members__joinedMonth
import tech.ghemotoc.ui.resources.spaces__members__member
import tech.ghemotoc.ui.resources.spaces__members__moderator
import tech.ghemotoc.ui.resources.spaces__members__title
import tech.ghemotoc.ui.resources.spaces__row__ownerDeleted
import tech.ghemotoc.ui.resources.spaces__runs__owner
import tech.ghemotoc.ui.stories.metaLine
import kotlin.time.Instant

/** The window. @param slug the space's address. */
@Composable
internal fun MembersWindow(slug: String, onClose: () -> Unit) {
    val title = stringResource(Res.string.spaces__members__title)
    PeopleListWindow(key = "members-$slug", title = title, empty = "", onClose = onClose) { backend ->
        SpaceRepository(backend.calls).members(slug).map { members -> members.map { it.listed() } }
    }
}

/** "Moderator · joined 4 May 2026" under the name. */
private suspend fun SpaceMemberAnswer.listed(): ListedPerson {
    val place = getString(
        when (role) {
            "owner" -> Res.string.spaces__runs__owner
            "moderator" -> Res.string.spaces__members__moderator
            else -> Res.string.spaces__members__member
        },
    )
    val joined = joinedAt?.let(Instant::parseOrNull)?.let {
        getString(Res.string.spaces__members__joinedMonth, shownDay(dayOf(it)))
    }
    val name = person?.shownName ?: getString(Res.string.spaces__row__ownerDeleted)
    return ListedPerson(name, person?.handle, metaLine(place, joined))
}
