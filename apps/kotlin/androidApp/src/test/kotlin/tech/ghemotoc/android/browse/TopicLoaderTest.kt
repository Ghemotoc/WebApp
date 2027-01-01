/* Following a genre or a tag, and the tags above its stories (S1-E16-39; board A06). */
package tech.ghemotoc.android.browse

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.search.FakeListDatabase
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.browse.Topic
import tech.ghemotoc.ui.browse.TopicLoader
import tech.ghemotoc.ui.browse.TopicNotice
import tech.ghemotoc.ui.browse.topic
import tech.ghemotoc.ui.stories.StoryListKind
import tech.ghemotoc.ui.stories.StoryListRequest

class TopicLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeListDatabase { question ->
        when (question.name) {
            "topic_tags" -> """["dragons","sea"]"""
            "topic_follow_state" -> "false"
            "set_topic_follow" -> question["should_follow"]
            else -> null
        }
    }

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = TopicLoader(scope, signIn, database, Topic("tag", "salt")).apply { read() }

    @Test
    fun `a member follows a tag and stops following it`() {
        val topic = open()
        assertEquals(false, topic.state.value.isFollowing)
        topic.follow(true)
        assertEquals(true, topic.state.value.isFollowing)
        assertEquals("salt", database.questions.last()["topic_key"])
        topic.follow(false)
        assertEquals(false, topic.state.value.isFollowing)
    }

    @Test
    fun `a visitor sees the tags and no Follow`() {
        signIn.value = SignInState.SignedOut
        val state = open().state.value
        assertEquals(listOf("dragons", "sea"), state.tags)
        assertNull(state.isFollowing)
        assertEquals(listOf("topic_tags"), database.questions.map { it.name })
    }

    @Test
    fun `a follow that isn't saved leaves the button and says so`() {
        val topic = open()
        val before = database.answer
        database.answer = { if (it.name == "set_topic_follow") null else before(it) }
        topic.follow(true)
        assertEquals(false, topic.state.value.isFollowing)
        assertEquals(TopicNotice.NotSaved, topic.state.value.notice)
        topic.noticeShown()
        assertNull(topic.state.value.notice)
    }

    @Test
    fun `only a genre's and a tag's list can be followed`() {
        assertEquals(Topic("category", "fiction"), StoryListRequest(StoryListKind.Category, "fiction").topic)
        assertEquals(Topic("tag", "salt"), StoryListRequest(StoryListKind.Tag, "salt").topic)
        assertNull(StoryListRequest(StoryListKind.Trending).topic)
        assertNull(StoryListRequest(StoryListKind.Genre, "cookery").topic)
    }
}
