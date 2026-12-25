/* What the forums' screens work out by themselves: the order, refusals, votes and drafts (S1-E16-24). */
package tech.ghemotoc.android.forums

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue
import tech.ghemotoc.android.search.FakeNotes
import tech.ghemotoc.core.database.ForumIndexRpc
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.ui.forums.ForumProblem
import tech.ghemotoc.ui.forums.ForumRefusal
import tech.ghemotoc.ui.forums.PostAnswer
import tech.ghemotoc.ui.forums.ThreadDraft
import tech.ghemotoc.ui.forums.ThreadDrafts
import tech.ghemotoc.ui.forums.ThreadPlace
import tech.ghemotoc.ui.forums.VotesAnswer
import tech.ghemotoc.ui.forums.forumPage
import tech.ghemotoc.ui.forums.forumProblemFor
import tech.ghemotoc.ui.forums.forumsInOrder
import tech.ghemotoc.ui.forums.plainWords
import tech.ghemotoc.ui.forums.withVote

private fun row(id: String, parent: String?, position: Int, isPinned: Boolean = false) =
    ForumIndexRpc.Row(id = id, slug = id, name = id, parentId = parent, position = position.toDouble(), isPinned = isPinned)

class ForumRulesTest {
    private val forums = forumsInOrder(
        listOf(
            row("deep", "help", 1),
            row("help", "writing", 2),
            row("swap", "writing", 1),
            row("writing", null, 2),
            row("news", null, 5, isPinned = true),
        ),
    )

    @Test
    fun `forums stand under their category, in the order they are given`() {
        assertEquals(listOf("news", "writing", "swap", "help", "deep"), forums.map { it.slug })
        assertEquals(listOf("news", "writing"), forums.filter { it.isCategory }.map { it.slug })
    }

    @Test
    fun `a forum's page lists the forums right under it`() {
        assertEquals(listOf("swap", "help"), forumPage(forums, "writing")?.inside?.map { it.slug })
        assertNull(forumPage(forums, "nowhere"))
    }

    @Test
    fun `a refusal is read by its code, then by its kind`() {
        val wait = DataResult.Failure(DataProblem.TooMany, "wait_minutes:12")
        assertEquals(ForumProblem(ForumRefusal.TooMany, 12), forumProblemFor(wait))
        assertEquals(ForumProblem(ForumRefusal.BodyLink), forumProblemFor(DataResult.Failure(DataProblem.Refused, "body:link")))
        assertEquals(ForumProblem(ForumRefusal.NotActive), forumProblemFor(DataResult.Failure(DataProblem.NotAllowed)))
        assertEquals(ForumProblem(ForumRefusal.Unreachable), forumProblemFor(DataResult.Failure(DataProblem.Offline)))
    }

    @Test
    fun `a vote changes the count only for upvotes`() {
        val post = PostAnswer(id = "p", number = 1, createdAt = "", votes = VotesAnswer(up = 3, mine = null, canVote = true))
        assertEquals(4, post.withVote("up").votes?.up)
        assertEquals(3, post.withVote("down").votes?.up)
        assertEquals(3, post.withVote("up").withVote("down").votes?.up)
        assertEquals(3, post.withVote("up").withVote(null).votes?.up)
    }

    @Test
    fun `a quoted post is one line without its marks`() =
        assertEquals("Read it aloud. One two", plainWords("**Read** it [aloud](https://x.org).\n\n> One\n> two"))

    @Test
    fun `a draft comes back to its writer, in the forum they stand in now`() {
        val notes = FakeNotes()
        ThreadDrafts(notes, "ana", ThreadPlace.InForum("help", "Help")).keep(ThreadDraft("ana", "help", "Tense", "Hm"))
        val again = ThreadDrafts(notes, "ana", ThreadPlace.InForum("swap", "Swap")).read()
        assertEquals(ThreadDraft("ana", "swap", "Tense", "Hm"), again)
    }

    @Test
    fun `nobody else sees a draft, and a space's draft stays in the space`() {
        val notes = FakeNotes()
        val inClass = ThreadPlace.InSpace("space-9b", "Class 9B", emptyList())
        ThreadDrafts(notes, "ana", inClass).keep(ThreadDraft("ana", "space-9b", "Homework"))
        assertTrue(ThreadDrafts(notes, "bo", inClass).read().isBlank)
        assertTrue(ThreadDrafts(notes, "ana", ThreadPlace.InForum("help", "Help")).read().isBlank)
        assertEquals("Homework", ThreadDrafts(notes, "ana", inClass).read().title)
    }

    @Test
    fun `an emptied draft leaves nothing on the phone`() {
        val notes = FakeNotes()
        ThreadDrafts(notes, "ana", ThreadPlace.InForum("help", "Help")).keep(ThreadDraft("ana", "help", " "))
        assertTrue(notes.kept.values.all { it == null })
    }
}
