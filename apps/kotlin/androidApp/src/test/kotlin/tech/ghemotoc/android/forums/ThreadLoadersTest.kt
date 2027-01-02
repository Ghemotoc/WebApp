/* A thread, a forum's list and a new thread: reading, answering, voting and sending (S1-E16-24). */
package tech.ghemotoc.android.forums

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.android.search.FakeNotes
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.forums.ForumField
import tech.ghemotoc.ui.forums.ForumRefusal
import tech.ghemotoc.ui.forums.ForumRepository
import tech.ghemotoc.ui.forums.NewThreadLoader
import tech.ghemotoc.ui.forums.ReplyStop
import tech.ghemotoc.ui.forums.ThreadDrafts
import tech.ghemotoc.ui.forums.ThreadListLoader
import tech.ghemotoc.ui.forums.ThreadLoader
import tech.ghemotoc.ui.forums.ThreadNotice
import tech.ghemotoc.ui.forums.ThreadPlace
import tech.ghemotoc.ui.forums.readTogether
import tech.ghemotoc.ui.spaces.SpaceRepository

private const val AT = "2026-12-23T10:00:00+00:00"

private fun postJson(number: Int) = """{"id":"p$number","number":$number,"created_at":"$AT","state":"live","body":"Words $number",
    "can_edit":true,"can_delete":true,"votes":{"up":1,"mine":null,"can_vote":true}}"""

private fun threadJson(posts: IntRange, more: Boolean = false, canReply: Boolean = true, extra: String = "") =
    """{"thread":{"id":"t","number":12,"title":"Tense","forum_slug":"help","can_reply":$canReply$extra},
    "posts":[${posts.joinToString { postJson(it) }}],"has_more":$more}"""

private const val LIST = """{"total":2,"has_more":false,"threads":[
    {"number":1,"title":"How it works","is_sticky":true},{"number":12,"title":"Tense","is_unread":true}]}"""

class ThreadLoadersTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "forum_thread" to threadJson(1..3),
            "record_forum_thread_view" to "true",
            "mark_forum_thread_read" to "{}",
            "mark_forums_read" to "{}",
            "reply_to_forum_thread" to """{"post_number":4}""",
            "edit_forum_post" to """{"edited_at":"$AT"}""",
            "delete_forum_post" to """{"thread_deleted":true}""",
            "vote_forum_post" to "\"up\"",
            "follow_forum_thread" to "true",
            "forum_thread_list" to LIST,
            "forum_index" to """[{"id":"f","slug":"help","name":"Help"},{"id":"g","slug":"swap","name":"Swap","parent_id":"f"}]""",
            "my_followed_threads" to "[]",
            "forum_new_for_you" to "[]",
            "mark_forum_thread_answer" to """{"answer_post_number":2}""",
            "space_list" to """{"total":0,"has_more":false,"spaces":[]}""",
            "forum_posting_rules" to """{"hint":"Paste the lines","word_limit":null}""",
            "start_forum_thread" to """{"thread_number":30,"forum_slug":"help"}""",
        ),
    )
    private val forums = ForumRepository(database, "en")

    private fun thread(openAt: Int? = null) = ThreadLoader(scope, signIn, forums, SpaceRepository(database), 12, openAt)

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a thread opens at the first new post and is marked as read`() {
        database.answers["forum_thread"] = threadJson(1..3, extra = ""","first_unread_post":2""")
        val thread = thread()
        assertEquals(2, thread.loader.page?.firstNew)
        assertEquals(2, thread.acting.value.goTo)
        assertTrue("mark_forum_thread_read" in database.asked)
    }

    @Test
    fun `a visitor reads and nothing is marked`() {
        signIn.value = SignInState.SignedOut
        assertEquals(3, thread().loader.page?.answer?.posts?.size)
        assertFalse("mark_forum_thread_read" in database.asked)
    }

    @Test
    fun `an empty reply says so and sends nothing`() {
        val thread = thread()
        thread.send()
        assertEquals(ForumRefusal.BodyEmpty, thread.acting.value.problem?.refusal)
        assertFalse("reply_to_forum_thread" in database.asked)
    }

    @Test
    fun `a sent reply leaves the field and the page goes to it`() {
        val thread = thread()
        thread.quote(thread.loader.page?.answer?.posts?.first(), "ana")
        assertEquals("Words 1", thread.acting.value.quote?.words)
        thread.type("Thanks")
        database.answers["forum_thread"] = threadJson(1..4)
        thread.send()
        assertEquals("", thread.acting.value.text)
        assertNull(thread.acting.value.quote)
        assertEquals(4, thread.acting.value.goTo)
        assertEquals(4, thread.loader.page?.answer?.posts?.size)
    }

    @Test
    fun `a refused reply stays in the field`() {
        val thread = thread()
        thread.type("Thanks")
        database.problems["reply_to_forum_thread"] = DataProblem.Offline
        thread.send()
        assertEquals("Thanks", thread.acting.value.text)
        assertEquals(ForumRefusal.Unreachable, thread.acting.value.problem?.refusal)
        assertFalse(thread.acting.value.isSaving)
    }

    @Test
    fun `an upvote counts at once, and a failed one says so`() {
        val thread = thread()
        val first = thread.loader.page!!.answer.posts.first()
        thread.vote(first, "up")
        assertEquals(2, thread.loader.page?.answer?.posts?.first()?.votes?.up)
        database.problems["vote_forum_post"] = DataProblem.Offline
        thread.vote(first, "up")
        assertEquals(ThreadNotice.VoteFailed, thread.acting.value.notice)
    }

    @Test
    fun `more replies come after the ones on the page`() {
        database.answers["forum_thread"] = threadJson(1..2, more = true)
        val thread = thread()
        database.answers["forum_thread"] = threadJson(3..4)
        thread.showMore()
        assertEquals(listOf(1, 2, 3, 4), thread.loader.page?.answer?.posts?.map { it.number })
        assertEquals(false, thread.loader.page?.answer?.hasMore)
    }

    @Test
    fun `deleting the only post closes the page`() {
        val thread = thread()
        thread.delete(thread.loader.page!!.answer.posts.first())
        assertTrue(thread.acting.value.isGone)
    }

    @Test
    fun `in a space the member isn't in, the thread offers to join only when they may`() {
        val inSpace = ""","space":{"slug":"magic","name":"Magic"}"""
        fun space(canJoin: Boolean) = """{"id":"s","slug":"magic","name":"Magic","forum_slug":"space-magic",
            "viewer":{"can_read":true,"can_join":$canJoin}}"""
        database.answers["forum_thread"] = threadJson(1..1, canReply = false, extra = inSpace)
        database.answers["space_page"] = space(canJoin = true)
        assertEquals(ReplyStop.JoinSpace, thread().loader.page?.stop)
        database.answers["space_page"] = space(canJoin = false)
        assertEquals(ReplyStop.OtherAgeGroup, thread().loader.page?.stop)
    }

    @Test
    fun `an opened thread and a forum marked as read are not new any more`() {
        val list = ThreadListLoader(scope, signIn, forums, "help")
        fun news() = (list.threads.state.value as ScreenState.Ready).value.items.count { it.isUnread }
        assertEquals(1, news())
        list.opened(12)
        assertEquals(0, news())
        list.threads.tryAgain()
        list.markAllRead(onFailed = { error("the mark was saved") })
        assertEquals(0, news())
    }

    @Test
    fun `a new thread names each empty field, then sends once both are written`() {
        val notes = FakeNotes()
        val place = ThreadPlace.InForum("swap", "Swap")
        val new = NewThreadLoader(scope, forums, ThreadDrafts(notes, "ana", place), place)
        assertEquals("Paste the lines", new.state.value.hint)
        assertEquals(listOf("swap"), new.state.value.forums.map { it.slug })
        new.post()
        assertEquals(ForumRefusal.TitleEmpty, new.state.value.problemOf(ForumField.Title)?.refusal)
        assertEquals(ForumRefusal.BodyEmpty, new.state.value.problemOf(ForumField.Body)?.refusal)
        new.title("Tense")
        assertNull(new.state.value.problemOf(ForumField.Title))
        new.body("Hm")
        assertTrue(notes.kept.values.any { it != null })
        new.post()
        assertEquals(30, new.state.value.started)
        assertTrue(notes.kept.values.all { it == null })
    }

    @Test
    fun `the first post is changed together with the thread's title, a reply without one`() {
        val thread = thread()
        val (first, reply) = thread.loader.page!!.answer.posts
        assertEquals("Tense", thread.loader.page!!.titleWith(first))
        assertNull(thread.loader.page!!.titleWith(reply))
        thread.edit(first, "Words", title = "  ")
        assertEquals(ForumRefusal.TitleEmpty, thread.acting.value.problem?.refusal)
        assertFalse("edit_forum_post" in database.asked)
        thread.edit(first, "Words", title = "Present tense")
        assertNull(thread.acting.value.problem)
        assertEquals(1, thread.acting.value.changed)
        assertTrue("edit_forum_post" in database.asked)
    }

    private val counts = """[{"forum_slug":"help","new_count":3},{"forum_slug":"space-class-9b","new_count":1}]"""

    @Test
    fun `Together says what is followed and how many threads are new`() = runBlocking {
        database.answers["my_followed_threads"] = """[{"title":"Tense","number":12,"first_unread_post":2,"new_count":4}]"""
        database.answers["forum_new_thread_counts"] = counts
        val page = (readTogether(forums, SpaceRepository(database), isMember = true) as DataResult.Success).value
        assertEquals(listOf(12L to 4), page.followed.map { it.number to it.newCount })
        assertEquals(1, page.newCounts["space-class-9b"])
    }

    @Test
    fun `followed threads with new posts stand apart from the others`() = runBlocking {
        database.answers["my_followed_threads"] =
            """[{"title":"Tense","number":12,"new_count":4},{"title":"Maps","number":13},{"title":"Names","number":14,"new_count":1}]"""
        database.answers["forum_new_thread_counts"] = counts
        val page = (readTogether(forums, SpaceRepository(database), isMember = true) as DataResult.Success).value
        assertEquals(listOf(12L, 14L), page.news.map { it.number })
        assertEquals(listOf(13L), page.followedWithoutNews.map { it.number })
    }

    @Test
    fun `new since the last visit lists the website's threads first and each one once`() = runBlocking {
        database.answers["forum_new_for_you"] =
            """[{"number":30,"title":"Rhyme","forum_name":"Help","new_count":2,"last_post_at":"2027-01-02T10:00:00+00:00"},
            {"number":12,"title":"Tense","forum_name":"Help","new_count":4,"last_post_at":"2027-01-01T10:00:00+00:00"}]"""
        database.answers["my_followed_threads"] =
            """[{"title":"Tense","number":12,"new_count":4},{"title":"Rhyme","number":30},{"title":"Maps","number":13}]"""
        database.answers["forum_new_thread_counts"] = counts
        val page = (readTogether(forums, SpaceRepository(database), isMember = true) as DataResult.Success).value
        assertEquals(listOf(30L, 12L), page.news.map { it.number })
        assertEquals(listOf(13L), page.followedWithoutNews.map { it.number })
    }

    @Test
    fun `the starter marks the reply that answered and the thread is read again`() {
        val thread = thread()
        val reply = thread.loader.page!!.answer.posts[1]
        database.answers["forum_thread"] = threadJson(1..3).replace(""""id":"p2",""", """"id":"p2","is_answer":true,""")
        thread.toggleAnswer(reply)
        assertTrue("mark_forum_thread_answer" in database.asked)
        assertTrue(thread.loader.page!!.answer.posts[1].isAnswer)
        assertNull(thread.acting.value.notice)
    }

    @Test
    fun `a refused mark says why`() {
        val thread = thread()
        database.problems["mark_forum_thread_answer"] = DataProblem.Offline
        thread.toggleAnswer(thread.loader.page!!.answer.posts[1])
        assertEquals(ThreadNotice.AnswerFailed, thread.acting.value.notice)
    }

    @Test
    fun `a visitor's Together asks nothing about them`() = runBlocking {
        val page = (readTogether(forums, SpaceRepository(database), isMember = false) as DataResult.Success).value
        assertTrue(page.followed.isEmpty() && page.joined.isEmpty() && page.newCounts.isEmpty())
        assertFalse("forum_new_thread_counts" in database.asked || "my_followed_threads" in database.asked)
        assertFalse("forum_new_for_you" in database.asked)
    }

    @Test
    fun `without the counts the forums still come`() = runBlocking {
        database.problems["forum_new_thread_counts"] = DataProblem.Offline
        assertTrue(forums.newCounts().isEmpty())
        assertTrue(readTogether(forums, SpaceRepository(database), isMember = true) is DataResult.Success)
    }
}
