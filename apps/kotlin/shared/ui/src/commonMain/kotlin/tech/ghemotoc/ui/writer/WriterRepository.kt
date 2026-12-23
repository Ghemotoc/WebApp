/*
 * Reads a writer's page and follows or unblocks them (APPS-HUB-6; the website's
 * src/features/people/api/).
 * Who calls it: WriterLoader and WriterShelvesViewModel.
 * What it calls next: the profile and follow functions. They decide who may see what: a profile
 * that is unknown, removed or blocks the reader is the same "nothing here".
 */
package tech.ghemotoc.ui.writer

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.FollowWriterRpc
import tech.ghemotoc.core.database.GetWriterProfileRpc
import tech.ghemotoc.core.database.ProfileActivityRpc
import tech.ghemotoc.core.database.ProfileAvatarLookRpc
import tech.ghemotoc.core.database.ProfileBookshelvesRpc
import tech.ghemotoc.core.database.WriterFollowStateRpc
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call

/** How many stories the page lists before "See every story" (board C04). */
const val STORIES_ON_PROFILE = 3

/** A writer's page for one reader. @property circleColour the writer's colour, or null when it didn't come. */
data class WriterContent(
    val profile: WriterProfileAnswer,
    val follow: WriterFollowAnswer,
    val publicShelves: Int,
    val isMember: Boolean,
    val circleColour: String? = null,
) {
    /** A member follows someone else, and nobody they block. */
    val canFollow: Boolean get() = isMember && !profile.isMe && !profile.iBlocked

    /** The stories the page lists. */
    val firstStories: List<WriterStoryAnswer> get() = profile.stories.take(STORIES_ON_PROFILE)

    /** True when the whole list says more than the page does. */
    val hasMoreStories: Boolean get() = profile.stories.size > STORIES_ON_PROFILE
}

/** Reads and changes one writer's page. @param interfaceLanguage "ro" or "en". */
class WriterRepository(private val calls: DatabaseCalls, private val interfaceLanguage: String) {
    private val blocks = BlockRepository(calls)

    /** The page, or the first problem; a profile that isn't shown is NotFound. */
    suspend fun page(handle: String, isMember: Boolean): DataResult<WriterContent> = coroutineScope {
        // Step 1: the parts, side by side.
        val look = async { look(handle) }
        val follow = async { follow(handle) }
        val activity = async { activity(handle) }
        val profile = when (val answer = profile(handle)) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value ?: return@coroutineScope DataResult.Failure(DataProblem.NotFound)
        }
        val followAnswer = follow.await()
        val activityAnswer = activity.await()
        // Step 2: a part that didn't come is a problem, not a writer with no followers.
        if (followAnswer is DataResult.Failure) return@coroutineScope followAnswer
        if (activityAnswer is DataResult.Failure) return@coroutineScope activityAnswer
        // Step 3: the page. A limited or blocked profile answers nothing for its activity.
        DataResult.Success(
            WriterContent(
                profile = profile,
                follow = (followAnswer as DataResult.Success).value ?: WriterFollowAnswer(),
                publicShelves = (activityAnswer as DataResult.Success).value?.publicBookshelves ?: 0,
                isMember = isMember,
                // Decoration: without it the circle takes a colour worked out from the username.
                circleColour = (look.await() as? DataResult.Success)?.value?.initialsColour,
            ),
        )
    }

    private suspend fun profile(handle: String): DataResult<WriterProfileAnswer?> = calls.call(
        GetWriterProfileRpc.NAME,
        GetWriterProfileRpc.Args(handle),
        GetWriterProfileRpc.Args.serializer(),
        WriterProfileAnswer.serializer().nullable,
    )

    private suspend fun look(handle: String): DataResult<WriterLookAnswer?> = calls.call(
        ProfileAvatarLookRpc.NAME,
        ProfileAvatarLookRpc.Args(handle),
        ProfileAvatarLookRpc.Args.serializer(),
        WriterLookAnswer.serializer().nullable,
    )

    private suspend fun follow(handle: String): DataResult<WriterFollowAnswer?> = calls.call(
        WriterFollowStateRpc.NAME,
        WriterFollowStateRpc.Args(handle),
        WriterFollowStateRpc.Args.serializer(),
        WriterFollowAnswer.serializer().nullable,
    )

    private suspend fun activity(handle: String): DataResult<WriterActivityAnswer?> = calls.call(
        ProfileActivityRpc.NAME,
        ProfileActivityRpc.Args(wantedHandle = handle, wantedLanguage = interfaceLanguage),
        ProfileActivityRpc.Args.serializer(),
        WriterActivityAnswer.serializer().nullable,
    )

    /** Follows or unfollows the writer; answers where that leaves the reader. */
    suspend fun setFollow(handle: String, shouldFollow: Boolean): DataResult<WriterFollowAnswer> = calls.call(
        FollowWriterRpc.NAME,
        FollowWriterRpc.Args(shouldFollow = shouldFollow, targetHandle = handle),
        FollowWriterRpc.Args.serializer(),
        WriterFollowAnswer.serializer(),
    )

    /** Ends the reader's block. */
    suspend fun unblock(handle: String): DataResult<Unit> = blocks.setBlock(handle, shouldBlock = false)

    /** The writer's public bookshelves, the one changed last first. */
    suspend fun shelves(handle: String): DataResult<List<PublicShelfAnswer>> {
        val answer = calls.call(
            ProfileBookshelvesRpc.NAME,
            ProfileBookshelvesRpc.Args(handle),
            ProfileBookshelvesRpc.Args.serializer(),
            ListSerializer(PublicShelfAnswer.serializer()).nullable,
        )
        return when (answer) {
            is DataResult.Failure -> answer
            is DataResult.Success -> answer.value?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)
        }
    }
}
