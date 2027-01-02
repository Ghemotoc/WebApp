/*
 * Reads spaces, and joins and leaves them (S1-E16-24; the website's src/features/spaces/api/).
 * Who calls it: SpacesLoader, SpaceLoader, TogetherLoader and ThreadLoader.
 * What it calls next: the same database functions as the website, which decide who may join.
 */
package tech.ghemotoc.ui.spaces

import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.JoinSpaceRpc
import tech.ghemotoc.core.database.LeaveSpaceRpc
import tech.ghemotoc.core.database.SearchSpacesRpc
import tech.ghemotoc.core.database.SpaceMemberListRpc
import tech.ghemotoc.core.database.SpaceListRpc
import tech.ghemotoc.core.database.SpaceModeratorsRpc
import tech.ghemotoc.core.database.SpacePageRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.forums.newThreadCounts
import tech.ghemotoc.ui.forums.orNotFound
import tech.ghemotoc.ui.state.Listed

/** How many spaces a page of a list has. */
private const val SPACES_A_PAGE = 20

/** The most the database sends at once: a member's own spaces come in one go. */
private const val MOST_JOINED = 50

/** What a request to join became. @property status active or pending. */
@Serializable
data class JoinedSpace(val status: String)

/** The spaces. */
class SpaceRepository(private val calls: DatabaseCalls) {
    /** The spaces this member is in, classes too. */
    suspend fun joined(): DataResult<List<SpaceAnswer>> =
        list(SpaceListRpc.Args(howMany = MOST_JOINED.toDouble(), joined = true)).map { it.spaces }

    /** How many threads are new for this member, by the address of the space's forum. */
    suspend fun newCounts(): Map<String, Int> = newThreadCounts(calls)

    /** The other open spaces, after the first [skip]. */
    suspend fun others(skip: Int): DataResult<Listed<SpaceAnswer>> =
        list(SpaceListRpc.Args(howMany = SPACES_A_PAGE.toDouble(), joined = false, skip = skip.toDouble()))
            .map { Listed(it.total, it.spaces) }

    private suspend fun list(args: SpaceListRpc.Args): DataResult<SpaceListAnswer> =
        calls.call(SpaceListRpc.NAME, args, SpaceListRpc.Args.serializer(), SpaceListAnswer.serializer())

    /** The spaces with [term] in their name or description. */
    suspend fun search(term: String, skip: Int): DataResult<Listed<SpaceAnswer>> = calls.call(
        SearchSpacesRpc.NAME,
        SearchSpacesRpc.Args(howMany = SPACES_A_PAGE.toDouble(), skip = skip.toDouble(), term = term),
        SearchSpacesRpc.Args.serializer(),
        SpaceListAnswer.serializer(),
    ).map { Listed(it.total, it.spaces) }

    /** One space, or NotFound when it isn't there for this reader. */
    suspend fun space(slug: String): DataResult<SpaceAnswer> = calls.call(
        SpacePageRpc.NAME,
        SpacePageRpc.Args(slug),
        SpacePageRpc.Args.serializer(),
        SpaceAnswer.serializer().nullable,
    ).orNotFound()

    /** Who helps the owner. */
    suspend fun moderators(slug: String): DataResult<List<SpaceModeratorAnswer>> = calls.call(
        SpaceModeratorsRpc.NAME,
        SpaceModeratorsRpc.Args(slug),
        SpaceModeratorsRpc.Args.serializer(),
        ListSerializer(SpaceModeratorAnswer.serializer()),
    )

    /** Everyone in the space, for the owner and for moderators who look after its members. */
    suspend fun members(slug: String): DataResult<List<SpaceMemberAnswer>> = calls.call(
        SpaceMemberListRpc.NAME,
        SpaceMemberListRpc.Args(slug),
        SpaceMemberListRpc.Args.serializer(),
        ListSerializer(SpaceMemberAnswer.serializer()),
    )

    /** Joins, or asks the owner where they decide. */
    suspend fun join(slug: String): DataResult<JoinedSpace> =
        calls.call(JoinSpaceRpc.NAME, JoinSpaceRpc.Args(slug = slug), JoinSpaceRpc.Args.serializer(), JoinedSpace.serializer())

    /** Leaves, or takes a waiting request back. */
    suspend fun leave(slug: String): DataResult<Unit> =
        calls.call(LeaveSpaceRpc.NAME, LeaveSpaceRpc.Args(slug), LeaveSpaceRpc.Args.serializer(), LeaveSpaceRpc.result)
}
