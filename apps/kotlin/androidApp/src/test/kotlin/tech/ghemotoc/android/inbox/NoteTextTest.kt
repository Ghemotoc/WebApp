/* What a notification says and where it leads (S1-E16-23). */
package tech.ghemotoc.android.inbox

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import tech.ghemotoc.ui.inbox.NoteAnswer
import tech.ghemotoc.ui.inbox.NoteChapter
import tech.ghemotoc.ui.inbox.NoteForumThread
import tech.ghemotoc.ui.inbox.NotePerson
import tech.ghemotoc.ui.inbox.NoteStory
import tech.ghemotoc.ui.inbox.Words
import tech.ghemotoc.ui.inbox.noteText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__rows__published
import tech.ghemotoc.ui.resources.notifications__what__assignmentDue

class NoteTextTest {
    private val note = NoteAnswer(
        id = "n1",
        kind = "new_chapter",
        at = "2026-12-23T10:00:00Z",
        actors = listOf(NotePerson("inkwolf", "inkwolf")),
        actorCount = 1,
        story = NoteStory("salt", "The Salt Mine Choir"),
        chapter = NoteChapter("abcd1234", "The lamp room", position = 3),
    )

    @Test
    fun `a new chapter names it, has the story under it and opens it`() {
        val text = assertNotNull(noteText(note, "en"))
        val title = assertIs<Words.Counted>(text.title)
        assertEquals(Res.plurals.appInbox__rows__published, title.text)
        assertEquals(Words.Plain("The lamp room"), title.gaps.last())
        assertEquals(Words.Plain("The Salt Mine Choir"), text.line)
        assertEquals("/s/salt/abcd1234", text.address)
    }

    @Test
    fun `the verb follows the names that show, not the people counted`() {
        val oneNameLeft = assertIs<Words.Counted>(noteText(note.copy(actorCount = 4), "ro")?.title)
        assertEquals(1, oneNameLeft.count)
        val two = note.copy(actors = note.actors + NotePerson("corbu", "corbu"), actorCount = 1)
        assertEquals(2, assertIs<Words.Counted>(noteText(two, "ro")?.title).count)
    }

    @Test
    fun `a comment leads to the comment`() {
        val text = noteText(note.copy(kind = "comment_on_chapter", commentId = "c9"), "en")
        assertEquals("/s/salt/abcd1234#comment-c9", text?.address)
    }

    @Test
    fun `a chapter that is gone leads nowhere`() {
        assertNull(noteText(note.copy(chapter = null), "en")?.address)
    }

    @Test
    fun `schoolwork that is due says so and opens its thread`() {
        val due = note.copy(kind = "assignment_due", forumThread = NoteForumThread(4, "class-7b", "Essay two"))
        val text = assertNotNull(noteText(due, "en"))
        val sentence = assertIs<Words.Line>(assertIs<Words.AsTitle>(text.title).words)
        assertEquals(Res.string.notifications__what__assignmentDue, sentence.text)
        assertEquals("/forums/class-7b/4", text.address)
    }

    @Test
    fun `a kind this app doesn't know is left out`() {
        assertNull(noteText(note.copy(kind = "something_new"), "en"))
    }

    @Test
    fun `a kind still has words when what it was about is gone`() {
        val kinds = listOf(
            "comment_reply", "comment_reactions", "new_follower", "forum_reply", "space_join_request", "story_finished",
            "story_completed", "series_new_book", "story_featured", "comments_resumed", "moderation_decision", "team_message", "report_outcome",
            "appeal_decided", "moderator_mail_reply", "tag_rejected", "story_changed_by_staff", "profile_changed_by_staff",
            "customisation_change_requested", "data_export_ready", "rank_reached", "space_join_approved", "class_archived",
            "landing_entries_open", "live_session_soon", "reading_reminder", "certificate_issued",
        )
        val bare = NoteAnswer("n2", "", "2026-12-23T10:00:00Z")
        for (kind in kinds) assertNotNull(noteText(bare.copy(kind = kind), "ro"), kind)
    }
}
