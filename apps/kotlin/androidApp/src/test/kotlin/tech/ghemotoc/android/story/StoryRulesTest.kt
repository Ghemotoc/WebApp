/*
 * What the story page decides from the story and the reader's place (APPS-HUB-2).
 */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Instant
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer.Status
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.ReadingPlaceAnswer
import tech.ghemotoc.ui.story.ReadingStep
import tech.ghemotoc.ui.story.StoryLibrary
import tech.ghemotoc.ui.story.canBlockWriter
import tech.ghemotoc.ui.story.canFollowStory
import tech.ghemotoc.ui.story.firstPublishedYear
import tech.ghemotoc.ui.story.firstRowFor
import tech.ghemotoc.ui.story.groupedNumber
import tech.ghemotoc.ui.story.isNewChapter
import tech.ghemotoc.ui.story.newestChapters
import tech.ghemotoc.ui.story.readingStep
import tech.ghemotoc.ui.story.totalWords

class StoryRulesTest {
    private val story = storyPage()
    private val atChapterTwo = StoryLibrary(place = ReadingPlaceAnswer("c-2", percent = 40.0, kindNumber = 2))

    @Test
    fun `the main button starts, continues or reads again`() {
        assertEquals(ReadingStep.Start("c-1"), readingStep(story, null))
        assertEquals(ReadingStep.Continue(ContinueTarget("c-2", "chapter", 2, 40)), readingStep(story, atChapterTwo))
        val finished = atChapterTwo.copy(shelf = LibraryShelf.FINISHED)
        assertEquals(ReadingStep.ReadAgain("c-1"), readingStep(story, finished))
    }

    @Test
    fun `a story with only drafts has nothing to read`() {
        val drafts = story.copy(chapters = story.chapters.map { it.copy(status = Status.DRAFT) })
        assertNull(readingStep(drafts, null))
        assertEquals(emptyList(), drafts.newestChapters)
        assertNull(drafts.totalWords)
    }

    @Test
    fun `the page lists the three newest published chapters, newest first`() {
        val lastIsDraft = story.withChapter(5) { it.copy(status = Status.DRAFT) }
        assertEquals(listOf("c-4", "c-3", "c-2"), lastIsDraft.newestChapters.map { it.code })
    }

    @Test
    fun `the length is left out while one chapter has no count`() {
        assertEquals(5000, story.totalWords)
        assertNull(story.withChapter(3) { it.copy(wordCount = null) }.totalWords)
    }

    @Test
    fun `a chapter is new for a week, and never before it is out`() {
        val chapter = story.chapters.first()
        assertTrue(isNewChapter(chapter, Instant.parse("2026-12-18T09:00:00Z")))
        assertFalse(isNewChapter(chapter, Instant.parse("2026-12-18T11:00:00Z")))
        assertFalse(isNewChapter(chapter, Instant.parse("2026-12-10T10:00:00Z")))
        assertFalse(isNewChapter(chapter.copy(publishedAt = null), Instant.parse("2026-12-18T09:00:00Z")))
    }

    @Test
    fun `only an ongoing public story can be followed, and only by a member`() {
        assertTrue(canFollowStory(memberPage()))
        assertFalse(canFollowStory(memberPage().copy(isMember = false)))
        assertFalse(canFollowStory(memberPage(story.copy(isPublic = false))))
        val completed = story.copy(completionStatus = StoryPageAnswer.CompletionStatus.COMPLETED)
        assertFalse(canFollowStory(memberPage(completed)))
    }

    @Test
    fun `a member can block the writer of someone else's story only`() {
        assertTrue(canBlockWriter(memberPage()))
        assertFalse(canBlockWriter(memberPage(story.copy(isOwner = true))))
        assertFalse(canBlockWriter(memberPage().copy(isMember = false)))
    }

    @Test
    fun `contents opens one row above the chapter being read`() {
        assertEquals(1, firstRowFor(memberPage(library = atChapterTwo)))
        assertEquals(0, firstRowFor(memberPage()))
    }

    @Test
    fun `a story shows the year of its first chapter`() {
        assertEquals(2025, firstPublishedYear(story))
        assertNull(firstPublishedYear(story.copy(firstPublishedAt = null)))
    }

    @Test
    fun `long numbers are grouped the way each language does it`() {
        assertEquals("32,400", groupedNumber(32_400, "en"))
        assertEquals("1.032.400", groupedNumber(1_032_400, "ro"))
        assertEquals("400", groupedNumber(400, "en"))
    }
}
