/*
 * What stands above the stories of a genre or a tag: Follow, and the tags that belong to it
 * (S1-E16-39; board A06; the website's src/features/discovery/components/TopicFollowBar.tsx).
 * Who calls it: StoryListViewModel makes the loader; StoryListScreen draws the parts.
 * What it calls next: topic_follow_state(), topic_tags() and set_topic_follow(), which decide who
 * may follow and which tags this reader may see.
 */
package tech.ghemotoc.ui.browse

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import tech.ghemotoc.core.database.SetTopicFollowRpc
import tech.ghemotoc.core.database.TopicFollowStateRpc
import tech.ghemotoc.core.database.TopicTagsRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.LinkChip
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.discovery__topicTags__related
import tech.ghemotoc.ui.resources.discovery__topicTags__top
import tech.ghemotoc.ui.resources.people__follow__failed
import tech.ghemotoc.ui.resources.people__follow__follow
import tech.ghemotoc.ui.resources.people__follow__followNamed
import tech.ghemotoc.ui.resources.people__follow__following
import tech.ghemotoc.ui.resources.people__follow__followingNamed
import tech.ghemotoc.ui.resources.people__follow__readOnly
import tech.ghemotoc.ui.stories.CountLine
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRequest
import tech.ghemotoc.ui.teamtexts.stringResource
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How many tags the line holds, as many as on the website. */
private const val TAGS_SHOWN = 8.0

/**
 * A genre of Search or a tag.
 *
 * @property kind the database's word for it: "category" or "tag".
 * @property key the genre's slug or the tag's name.
 */
data class Topic(val kind: String, val key: String)

/** The topic a list is about, or null for a list that can't be followed, such as Trending. */
val StoryListRequest.topic: Topic?
    get() = when (kind) {
        StoryListKind.Category, StoryListKind.Tag -> key?.let { Topic(kind.key, it) }
        else -> null
    }

/** Why a follow didn't change. */
enum class TopicNotice { NotSaved, NotAllowed }

/**
 * What stands above the stories.
 *
 * @property isFollowing null for a visitor and while it can't be read: then there is no button.
 * @property tags the tags of the genre, or the ones related to the tag, without the "#".
 */
data class TopicState(val isFollowing: Boolean? = null, val tags: List<String> = emptyList(), val notice: TopicNotice? = null)

/**
 * Reads and changes what stands above the stories. The list is whole without it, so a problem while
 * reading means no button or no tags, never a page that fails.
 */
class TopicLoader(
    private val scope: CoroutineScope,
    private val signInState: Flow<SignInState>,
    private val calls: DatabaseCalls,
    private val topic: Topic,
) {
    private val current = MutableStateFlow(TopicState())
    private var isSaving = false

    /** What to draw. */
    val state: StateFlow<TopicState> = current.asStateFlow()

    /** Asks for both parts, and for the follow again when somebody signs in or out. */
    fun read() {
        scope.launch {
            val tags = tags()
            current.update { it.copy(tags = tags) }
        }
        scope.launch {
            signInState.collectLatest { signedIn ->
                val isFollowing = if (signedIn == SignInState.SignedIn) isFollowing() else null
                current.update { it.copy(isFollowing = isFollowing) }
            }
        }
    }

    private suspend fun tags(): List<String> {
        val args = TopicTagsRpc.Args(howMany = TAGS_SHOWN, topicKey = topic.key, topicKind = topic.kind)
        val answer = calls.call(TopicTagsRpc.NAME, args, TopicTagsRpc.Args.serializer(), ListSerializer(String.serializer()))
        return if (answer is DataResult.Success) answer.value else emptyList()
    }

    private suspend fun isFollowing(): Boolean? {
        val args = TopicFollowStateRpc.Args(topicKey = topic.key, topicKind = topic.kind)
        val answer = calls.call(TopicFollowStateRpc.NAME, args, TopicFollowStateRpc.Args.serializer(), Boolean.serializer().nullable)
        return if (answer is DataResult.Success) answer.value else null
    }

    /** Follows the topic, or stops following it. A second tap waits for the first. */
    fun follow(shouldFollow: Boolean) {
        if (isSaving) return
        isSaving = true
        scope.launch {
            val args = SetTopicFollowRpc.Args(shouldFollow, topicKey = topic.key, topicKind = topic.kind)
            when (val answer = calls.call(SetTopicFollowRpc.NAME, args, SetTopicFollowRpc.Args.serializer(), Boolean.serializer())) {
                is DataResult.Success -> current.update { it.copy(isFollowing = answer.value) }
                is DataResult.Failure -> {
                    val isRefused = answer.problem == DataProblem.NotAllowed
                    current.update { it.copy(notice = if (isRefused) TopicNotice.NotAllowed else TopicNotice.NotSaved) }
                }
            }
            isSaving = false
        }
    }

    /** The line was shown. */
    fun noticeShown() = current.update { it.copy(notice = null) }
}

/**
 * How many stories, Follow at the end of that line, and the tags under it.
 *
 * @param count "1,240 stories", or null while the list is read or empty.
 * @param title the list's name, said with the button.
 * @param onOpenTag opens a tag's own list.
 */
@Composable
internal fun TopicHead(
    topic: Topic,
    state: TopicState,
    count: String?,
    title: String,
    onFollow: (Boolean) -> Unit,
    onOpenTag: (String) -> Unit,
) {
    Column(Modifier.fillMaxWidth()) {
        if (count != null || state.isFollowing != null) {
            CountLine(count) { if (state.isFollowing != null) FollowSmall(state.isFollowing, title, onFollow) }
        }
        if (state.tags.isNotEmpty()) TagLine(topic, state.tags, onOpenTag)
    }
}

/** Follow, or Following with a tick, which stays pressed. @param title the genre, tag or writer, said with the button. */
@Composable
internal fun FollowSmall(isFollowing: Boolean, title: String, onFollow: (Boolean) -> Unit) = QuietButton(
    stringResource(if (isFollowing) Res.string.people__follow__following else Res.string.people__follow__follow),
    onClick = { onFollow(!isFollowing) },
    icon = if (isFollowing) GhemotocIcons.Check else null,
    isSelected = isFollowing,
    spokenText = stringResource(if (isFollowing) Res.string.people__follow__followingNamed else Res.string.people__follow__followNamed, title),
    isSmall = true,
)

/** The tags on one line that scrolls sideways; with large text under each other, so that none hides. */
@Composable
private fun TagLine(topic: Topic, tags: List<String>, onOpenTag: (String) -> Unit) {
    val isTag = topic.kind == StoryListKind.Tag.key
    val name = stringResource(if (isTag) Res.string.discovery__topicTags__related else Res.string.discovery__topicTags__top)
    val line = Modifier.fillMaxWidth().padding(top = GhemotocSpace.tiny).semantics { contentDescription = name }
    val chips = @Composable {
        tags.forEach { tag ->
            // As wide as its words: on a line without an end, a chip would shrink to one letter.
            Box(Modifier.width(IntrinsicSize.Max)) { LinkChip("#$tag", { onOpenTag(tag) }) }
        }
    }
    if (hasLargeText()) {
        ChipRow(line, chips = chips)
    } else {
        Row(line.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(GhemotocSpace.small)) { chips() }
    }
}

/** The line for each notice. */
@Composable
internal fun topicNoticeWords(notice: TopicNotice?): String? = when (notice) {
    null -> null
    TopicNotice.NotSaved -> stringResource(Res.string.people__follow__failed)
    TopicNotice.NotAllowed -> stringResource(Res.string.people__follow__readOnly)
}
