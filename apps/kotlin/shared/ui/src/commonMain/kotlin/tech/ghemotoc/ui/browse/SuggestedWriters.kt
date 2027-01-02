/*
 * The writers Browse suggests: new and rising ones, and the ones to follow this week (S1-E16-116; the
 * website's RisingWritersCards and ReadWritersToFollow, board A04).
 * Who calls it: BrowseRepository reads them; BrowseScreen draws them.
 * What it calls next: rising_writers() and writers_to_follow_now(). They decide who may be suggested:
 * nobody across a block, never the reader, only writers who want it and are old enough.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.RisingWritersRpc
import tech.ghemotoc.core.database.WriterFollowStateRpc
import tech.ghemotoc.core.database.WritersToFollowNowRpc
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.people.PersonRow
import tech.ghemotoc.ui.recipes.wordsInSentence
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__risingWriters__followers
import tech.ghemotoc.ui.resources.discovery__risingWriters__stories
import tech.ghemotoc.ui.resources.discovery__risingWriters__title
import tech.ghemotoc.ui.resources.discovery__risingWriters__writes
import tech.ghemotoc.ui.resources.discovery__writersToFollow__title
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.categoryName
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.teamtexts.pluralStringResource
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.writer.WriterFollowAnswer

/** How many writers each part shows (board A04). */
private const val WRITERS_SHOWN = 3

/**
 * One writer, as rising_writers() and writers_to_follow_now() write them.
 *
 * @property name the pen name, or the username when there is none.
 * @property headline the writer's own line from their page, or null.
 * @property storyCount how many stories this reader may see.
 * @property isFollowing null for a visitor and when it can't be read: then there is no button.
 */
@Serializable
data class SuggestedWriter(
    val handle: String,
    @SerialName("display_name") val name: String,
    @SerialName("category_slug") val categorySlug: String? = null,
    val headline: String? = null,
    @SerialName("story_count") val storyCount: Int? = null,
    @SerialName("follower_count") val followerCount: Int? = null,
    val isFollowing: Boolean? = null,
)

/** writers_to_follow_now()'s answer; who chose them, the team or the week's numbers, isn't shown. */
@Serializable
private data class WritersToFollow(val writers: List<SuggestedWriter> = emptyList())

/** Both parts of the page. @property rising new and rising writers. @property toFollow this week's. */
data class SuggestedWriters(val rising: List<SuggestedWriter> = emptyList(), val toFollow: List<SuggestedWriter> = emptyList()) {
    /** The same writers after the reader followed [handle] or stopped; one writer may stand in both parts. */
    fun following(handle: String, isFollowing: Boolean): SuggestedWriters {
        val changed = { writer: SuggestedWriter -> if (writer.handle == handle) writer.copy(isFollowing = isFollowing) else writer }
        return SuggestedWriters(rising.map(changed), toFollow.map(changed))
    }
}

/** Reads the writers. The page is whole without them, so a problem means none. */
internal class SuggestedWritersRepository(private val calls: DatabaseCalls) {
    /** Both parts, with what a member follows already. */
    suspend fun read(isMember: Boolean): SuggestedWriters = coroutineScope {
        // Step 1: the two lists, in the database's order.
        val rising = async { listed(calls.call(RisingWritersRpc.NAME, RisingArgs, RisingWritersRpc.Args.serializer(), Rows)) }
        val toFollow = async { calls.call(WritersToFollowNowRpc.NAME, null, WritersToFollow.serializer()) }
        val found = SuggestedWriters(
            rising.await().take(WRITERS_SHOWN),
            (toFollow.await() as? DataResult.Success)?.value?.writers.orEmpty().take(WRITERS_SHOWN),
        )
        if (!isMember) return@coroutineScope found
        // Step 2: Follow or Following, asked once for each writer.
        val handles = (found.rising + found.toFollow).map { it.handle }.distinct()
        val follows = handles.map { async { it to isFollowing(it) } }.awaitAll().toMap()
        val withFollow = { writer: SuggestedWriter -> writer.copy(isFollowing = follows[writer.handle]) }
        SuggestedWriters(found.rising.map(withFollow), found.toFollow.map(withFollow))
    }

    private fun listed(answer: DataResult<List<SuggestedWriter>>): List<SuggestedWriter> =
        (answer as? DataResult.Success)?.value.orEmpty()

    private suspend fun isFollowing(handle: String): Boolean? {
        val args = WriterFollowStateRpc.Args(handle)
        val answer = calls.call(WriterFollowStateRpc.NAME, args, WriterFollowStateRpc.Args.serializer(), WriterFollowAnswer.serializer().nullable)
        return (answer as? DataResult.Success)?.value?.following
    }

    private companion object {
        val Rows: KSerializer<List<SuggestedWriter>> = ListSerializer(SuggestedWriter.serializer())

        /** As many as the website asks for. */
        val RisingArgs = RisingWritersRpc.Args(pageSize = 20.0)
    }
}

/** "New and rising writers"; the name opens the list of their stories. @param onFollow follows or stops. */
internal fun LazyListScope.risingWriters(writers: List<SuggestedWriter>, onFollow: (String, Boolean) -> Unit) {
    if (writers.isEmpty()) return
    item(key = "rising-writers") {
        val navigator = LocalAppNavigator.current
        PageSection(top = GhemotocSpace.medium) {
            // No count: the list behind the name holds their stories, not the writers.
            SectionTitle(
                stringResource(Res.string.discovery__risingWriters__title),
                count = null,
                onOpen = { navigator.open(AppRoute.StoryList(StoryListKind.Rising)) },
            )
        }
    }
    writerRows("rising", writers, onFollow)
}

/** "Writers to follow this week". */
internal fun LazyListScope.writersToFollow(writers: List<SuggestedWriter>, onFollow: (String, Boolean) -> Unit) {
    if (writers.isEmpty()) return
    item(key = "writers-to-follow") { PageSection { SectionTitle(stringResource(Res.string.discovery__writersToFollow__title)) } }
    writerRows("to-follow", writers, onFollow)
}

/** A row for each writer. @param part keeps the keys apart when a writer stands in both parts. */
private fun LazyListScope.writerRows(part: String, writers: List<SuggestedWriter>, onFollow: (String, Boolean) -> Unit) =
    pageRows(writers, key = { "$part-${it.handle}" }) { writer ->
        val follow: @Composable () -> Unit = {
            if (writer.isFollowing != null) FollowSmall(writer.isFollowing, writer.name) { onFollow(writer.handle, it) }
        }
        if (!hasLargeText()) return@pageRows WriterRow(writer, follow)
        // Large words need the whole line, so Follow stands under them.
        Column(Modifier.padding(bottom = GhemotocSpace.medium)) {
            LastRow { WriterRow(writer) }
            follow()
        }
    }

/** The writer, with [button] at the end of the row. */
@Composable
private fun WriterRow(writer: SuggestedWriter, button: @Composable () -> Unit = {}) {
    val navigator = LocalAppNavigator.current
    val line = listOfNotNull(writerLine(writer), totalsLine(writer)).joinToString("\n").ifEmpty { null }
    PersonRow(writer.name, writer.handle, line, onOpen = { navigator.open(AppRoute.Writer(writer.handle)) }, button = button)
}

/** The writer's own headline, or "Writes fiction" from the kind most of their stories are. */
@Composable
private fun writerLine(writer: SuggestedWriter): String? {
    if (!writer.headline.isNullOrBlank()) return writer.headline
    val category = writer.categorySlug?.let { categoryName(it) } ?: return null
    return stringResource(Res.string.discovery__risingWriters__writes, wordsInSentence(stringResource(category), interfaceLanguage()))
}

/** "2 stories · 640 followers"; a zero is left out, as on the website (S1-E20-02). */
@Composable
private fun totalsLine(writer: SuggestedWriter): String? {
    val language = interfaceLanguage()
    val stories = writer.storyCount?.takeIf { it > 0 }?.let {
        pluralStringResource(Res.plurals.discovery__risingWriters__stories, it, groupedNumber(it, language))
    }
    val followers = writer.followerCount?.takeIf { it > 0 }?.let {
        pluralStringResource(Res.plurals.discovery__risingWriters__followers, it, groupedNumber(it, language))
    }
    return metaLine(stories, followers).ifEmpty { null }
}
