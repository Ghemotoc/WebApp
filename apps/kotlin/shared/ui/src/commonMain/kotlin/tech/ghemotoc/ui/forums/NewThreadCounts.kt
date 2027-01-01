/*
 * How many threads are new in each forum and space: "3 new" at the end of a row (S1-E16-39; boards
 * F01 and F06).
 * Who calls it: ForumRepository and SpaceRepository read them; the rows of Together, a forum and
 * Spaces draw them.
 * What it calls next: the database function forum_new_thread_counts(), one question for a whole page.
 */
package tech.ghemotoc.ui.forums

import androidx.compose.runtime.Composable
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import org.jetbrains.compose.resources.pluralStringResource
import tech.ghemotoc.core.database.ForumNewThreadCountsRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.forums__newForYou__count

/** One forum with something new. @property forumSlug a space's is "space-" and its own. */
@Serializable
private data class NewCountAnswer(
    @SerialName("forum_slug") val forumSlug: String,
    @SerialName("new_count") val newCount: Int,
)

/**
 * The new threads of each forum by its address, only for a member. The counts stand beside rows that
 * are right without them, so an answer that doesn't come leaves them out instead of stopping the page.
 */
internal suspend fun newThreadCounts(calls: DatabaseCalls): Map<String, Int> {
    val answer = calls.call(ForumNewThreadCountsRpc.NAME, null, ListSerializer(NewCountAnswer.serializer()))
    return (answer as? DataResult.Success)?.value.orEmpty().associate { it.forumSlug to it.newCount }
}

/** "3 new", or null when there is nothing new. */
@Composable
internal fun newCountWords(count: Int): String? =
    if (count > 0) pluralStringResource(Res.plurals.forums__newForYou__count, count, count) else null
