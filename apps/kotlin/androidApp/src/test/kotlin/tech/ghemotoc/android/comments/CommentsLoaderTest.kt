/* A chapter's comments: reading, sending, the questions before sending, and changes (S1-E16-36). */
package tech.ghemotoc.android.comments

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.core.database.ReactionKind
import tech.ghemotoc.data.CommentLimits
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.HelpPage
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.comments.CommentCount
import tech.ghemotoc.ui.comments.CommentCounter
import tech.ghemotoc.ui.comments.CommentNotice
import tech.ghemotoc.ui.comments.CommentOrder
import tech.ghemotoc.ui.comments.CommentPlace
import tech.ghemotoc.ui.comments.CommentProblem
import tech.ghemotoc.ui.comments.CommentRepository
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.comments.CommentsLoader
import tech.ghemotoc.ui.comments.commentProblemFor
import tech.ghemotoc.ui.notes.ChosenWords
import tech.ghemotoc.ui.posting.BeforePosting
import tech.ghemotoc.ui.posting.PostingChecks
import tech.ghemotoc.ui.posting.PostingQuestion

private const val AT = "2026-12-23T10:00:00+00:00"

private fun commentJson(id: String, extra: String = "") =
    """{"id":"$id","author":{"handle":"mara","display_name":"Mara"},"created_at":"$AT","body":"Words $id",
    "can_delete":true,"reactions":{"counts":{"heart":2},"mine":null}$extra}"""

private fun pageJson(vararg comments: String, hasMore: Boolean = false, extra: String = "") =
    """{"total":${comments.size},"has_more":$hasMore,"comments":[${comments.joinToString()}]$extra}"""

/** The member's rules, phrases and switch, without a database. */
private class FakeChecks : PostingChecks {
    var cards = emptyList<HelpPage>()
    var phrases = listOf("idiot")
    var asksAboutDetails = true
    var finished = 0

    override suspend fun rulesCards(): List<HelpPage> = cards
    override suspend fun nudgePhrases(): List<String> = phrases
    override suspend fun checksDetails(): Boolean = asksAboutDetails
    override suspend fun finishRules() {
        finished += 1
        cards = emptyList()
    }
}

class CommentsLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val chapter = CommentedChapter("salt", "abcd1234")
    private val checks = FakeChecks()
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "chapter_comments" to pageJson(commentJson("a"), commentJson("b")),
            "post_comment" to """{"id":"new"}""",
            "delete_comment" to "true",
            "restore_comment" to "true",
            "downvote_comment" to "true",
            "react_to_comment" to """{"counts":{"heart":3},"mine":"heart"}""",
            "paragraph_comments" to pageJson(commentJson("n")),
            "post_paragraph_comment" to """{"id":"new"}""",
            "post_passage_comment" to """{"id":"new"}""",
            "end_my_comment_pause" to """{"outcome":"ok"}""",
        ),
    )

    private fun loader(openAt: String? = null, place: CommentPlace? = null) = CommentsLoader(
        scope,
        signIn,
        CommentRepository(database),
        BeforePosting(checks),
        { CommentLimits(3000, 500) },
        chapter.copy(place = place),
        openAt,
    )

    private fun CommentsLoader.ids() = loader.page?.answer?.comments?.map { it.id }
    private fun CommentsLoader.first() = loader.page!!.answer.comments.first()
    private fun times(name: String) = database.asked.count { it == name }

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `an empty comment says so and sends nothing`() {
        val comments = loader()
        comments.type("   ")
        comments.send()
        assertEquals(CommentProblem.Empty, comments.acting.value.problem)
        assertFalse("post_comment" in database.asked)
    }

    @Test
    fun `a sent comment leaves the field and the page goes to it`() {
        val comments = loader()
        comments.type("Lovely")
        comments.markSpoiler(true)
        database.answers["chapter_comments"] = pageJson(commentJson("new"), commentJson("a"), commentJson("b"))
        comments.send()
        val acting = comments.acting.value
        assertEquals("", acting.text)
        assertFalse(acting.isSpoiler)
        assertEquals("new", acting.goTo)
        assertEquals(listOf("new", "a", "b"), comments.ids())
    }

    @Test
    fun `a refused comment stays in the field`() {
        val comments = loader()
        comments.type("Lovely")
        database.problems["post_comment"] = DataProblem.Offline
        comments.send()
        assertEquals("Lovely", comments.acting.value.text)
        assertEquals(CommentProblem.Unreachable, comments.acting.value.problem)
        assertFalse(comments.acting.value.isSaving)
    }

    @Test
    fun `a reply on a paragraph has the paragraph's limit`() {
        database.answers["chapter_comments"] = pageJson(commentJson("a", ""","paragraph":4"""), commentJson("b"))
        val comments = loader()
        assertEquals(3000, comments.acting.value.limit)
        assertEquals(CommentPlace.Paragraph(4), comments.first().place)
        comments.replyTo(comments.first())
        assertEquals(500, comments.acting.value.limit)
    }

    @Test
    fun `words that can hurt are asked about once and can still go out`() {
        val comments = loader()
        comments.type("You idiot")
        comments.send()
        assertEquals(PostingQuestion.KindWords, comments.acting.value.question)
        comments.changeText()
        assertNull(comments.acting.value.question)
        assertEquals("You idiot", comments.acting.value.text)
        comments.send()
        comments.sendAnyway()
        assertEquals(1, times("post_comment"))
    }

    @Test
    fun `contact details come after the kind words, and only while the switch is on`() {
        val comments = loader()
        comments.type("You idiot, write to ana@example.com")
        comments.send()
        comments.sendAnyway()
        assertEquals(PostingQuestion.ContactDetails, comments.acting.value.question)
        comments.sendAnyway()
        assertEquals(1, times("post_comment"))

        checks.asksAboutDetails = false
        comments.type("Write to ana@example.com")
        comments.send()
        assertEquals(2, times("post_comment"))
    }

    @Test
    fun `new words are asked about again`() {
        val comments = loader()
        comments.type("You idiot")
        comments.send()
        database.problems["post_comment"] = DataProblem.Offline
        comments.sendAnyway()
        comments.type("Such an idiot")
        comments.send()
        assertEquals(PostingQuestion.KindWords, comments.acting.value.question)
    }

    @Test
    fun `the short rules come first, and the words wait for Send`() {
        checks.cards = listOf(HelpPage("rules-walkthrough-1", "Be kind", "safety", "Words"))
        val comments = loader()
        comments.type("Lovely")
        comments.send()
        assertIs<PostingQuestion.Rules>(comments.acting.value.question)
        comments.finishRules()
        assertEquals(1, checks.finished)
        assertEquals("Lovely", comments.acting.value.text)
        assertFalse("post_comment" in database.asked)
        comments.send()
        assertEquals(1, times("post_comment"))
    }

    @Test
    fun `a deleted comment can come back`() {
        val comments = loader()
        val first = comments.first()
        database.answers["chapter_comments"] = pageJson(commentJson("b"))
        comments.delete(first)
        assertEquals(listOf("b"), comments.ids())
        val notice = assertIs<CommentNotice.Deleted>(comments.acting.value.notice)
        database.answers["chapter_comments"] = pageJson(commentJson("a"), commentJson("b"))
        comments.undo(notice)
        assertEquals(listOf("a", "b"), comments.ids())
        assertNull(comments.acting.value.notice)
    }

    @Test
    fun `a reaction counts once it is saved, and a refused one says why`() {
        val comments = loader()
        comments.react(comments.first(), ReactionKind.HEART)
        assertEquals(ReactionKind.HEART, comments.first().reactions.mine)
        assertEquals(3, comments.first().reactions.counts[ReactionKind.HEART])
        database.problems["react_to_comment"] = DataProblem.NotAllowed
        comments.react(comments.first(), ReactionKind.SAD)
        assertEquals(CommentNotice.ReactionFailed(isRefused = true), comments.acting.value.notice)
        assertEquals(ReactionKind.HEART, comments.first().reactions.mine)
    }

    @Test
    fun `a downvote says who sees it, and taking it back says nothing`() {
        val comments = loader()
        comments.toggleDownvote(comments.first())
        assertTrue(comments.first().isDownvotedByMe)
        assertEquals(CommentNotice.DownvoteSent, comments.acting.value.notice)
        comments.noticeShown()
        comments.toggleDownvote(comments.first())
        assertFalse(comments.first().isDownvotedByMe)
        assertNull(comments.acting.value.notice)
    }

    @Test
    fun `more comments come after those on the page, each once`() {
        database.answers["chapter_comments"] = pageJson(commentJson("a"), commentJson("b"), hasMore = true)
        val comments = loader()
        database.answers["chapter_comments"] = pageJson(commentJson("b"), commentJson("c"))
        comments.showMore()
        assertEquals(listOf("a", "b", "c"), comments.ids())
        assertEquals(false, comments.loader.page?.answer?.hasMore)
    }

    @Test
    fun `a linked comment that is nowhere is looked for on ten pages at most`() {
        database.answers["chapter_comments"] = pageJson(commentJson("a"), hasMore = true)
        loader(openAt = "gone")
        assertEquals(10, times("chapter_comments"))
    }

    @Test
    fun `another order reads the comments from the start`() {
        val comments = loader()
        comments.sort(CommentOrder.Oldest)
        assertEquals(CommentOrder.Oldest, comments.loader.page?.order)
        assertEquals(2, times("chapter_comments"))
        comments.sort(CommentOrder.Oldest)
        assertEquals(2, times("chapter_comments"))
    }

    @Test
    fun `only an account that can change stories opens comments again`() {
        val comments = loader()
        database.answers["end_my_comment_pause"] = """{"outcome":"not_active"}"""
        comments.resume()
        assertEquals(CommentNotice.ResumeFailed(isRefused = true), comments.acting.value.notice)
        database.answers["end_my_comment_pause"] = """{"outcome":"ok"}"""
        comments.resume()
        assertEquals(2, times("chapter_comments"))
    }

    @Test
    fun `the database's reasons become the website's words`() {
        fun problem(problem: DataProblem, hint: String? = null) = commentProblemFor(DataResult.Failure(problem, hint))
        assertEquals(CommentProblem.FollowersOnly, problem(DataProblem.NotAllowed, "followers_only"))
        assertEquals(CommentProblem.ReadOnly, problem(DataProblem.NotAllowed))
        assertEquals(CommentProblem.TooMany(7), problem(DataProblem.TooMany, "wait_minutes:7"))
        assertEquals(CommentProblem.Paused(AT), problem(DataProblem.Paused, "paused_until:$AT"))
        assertEquals(CommentProblem.Off, problem(DataProblem.Paused))
        assertEquals(CommentProblem.TooManyLinks, problem(DataProblem.Refused, "too_many_links"))
        assertEquals(CommentProblem.TooLong, problem(DataProblem.Refused, "paragraph_too_long:500"))
        assertEquals(CommentProblem.Refused, problem(DataProblem.Refused))
    }

    @Test
    fun `the chip has a number once it is read, and goes when there is no page to open`() {
        val counter = CommentCounter(scope, CommentRepository(database), chapter)
        assertEquals(CommentCount(0, hasPage = true), counter.count.value)
        counter.read()
        assertEquals(CommentCount(2, hasPage = true), counter.count.value)
        database.answers["chapter_comments"] = pageJson(extra = ""","comments_enabled":false""")
        counter.read()
        assertEquals(CommentCount(0, hasPage = false), counter.count.value)
    }

    @Test
    fun `a note goes on its paragraph, with the paragraph's limit`() {
        val notes = loader(place = CommentPlace.Paragraph(4))
        assertEquals(listOf("n"), notes.ids())
        assertEquals("4", database.sentTo("paragraph_comments", "block_number"))
        assertEquals(500, notes.acting.value.limit)
        notes.type("Lovely")
        notes.send()
        assertEquals("4", database.sentTo("post_paragraph_comment", "block_number"))
        assertFalse("chapter_comments" in database.asked)
    }

    @Test
    fun `a note on chosen words says where they stand, and the next one is on the whole paragraph`() {
        val notes = loader(place = CommentPlace.Paragraph(4))
        notes.choose(ChosenWords("Three. Four.", 9, 21))
        notes.type("Lovely")
        notes.send()
        assertEquals("Three. Four.", database.sentTo("post_passage_comment", "quote"))
        assertEquals("9", database.sentTo("post_passage_comment", "start_offset"))
        assertEquals("21", database.sentTo("post_passage_comment", "end_offset"))
        assertEquals("4", database.sentTo("post_passage_comment", "end_block"))
        assertNull(notes.acting.value.words)
    }

    @Test
    fun `an answer to a note is on no words of its own`() {
        val notes = loader(place = CommentPlace.Paragraph(4))
        notes.choose(ChosenWords("Three.", 9, 15))
        notes.replyTo(notes.first())
        notes.type("Lovely")
        notes.send()
        assertTrue("post_comment" in database.asked)
        assertFalse("post_passage_comment" in database.asked)
    }

    @Test
    fun `words that left the chapter, and too many of them, have their own reasons`() {
        fun problem(hint: String) = commentProblemFor(DataResult.Failure(DataProblem.Refused, hint))
        assertEquals(CommentProblem.QuoteGone, problem("quote_not_found"))
        assertEquals(CommentProblem.QuoteTooLong, problem("quote_too_long"))
    }
}

/** One thing that came with the last question called [name]. */
private fun FakeHomeDatabase.sentTo(name: String, argument: String): String? = sent[name]?.get(argument)?.jsonPrimitive?.content
