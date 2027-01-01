/*
 * What the chapter somebody is reading says at the end of its row, and dates that stay whole (S1-E16-50).
 */
package tech.ghemotoc.android.story

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.ui.components.keepingTogether
import tech.ghemotoc.ui.home.ReadingPlaceAnswer
import tech.ghemotoc.ui.story.ChapterPlace
import tech.ghemotoc.ui.story.StoryLibrary
import tech.ghemotoc.ui.story.StoryPageContent
import tech.ghemotoc.ui.story.chapterListRows
import tech.ghemotoc.ui.story.ChapterListRow
import tech.ghemotoc.ui.story.minutesLeftHere
import tech.ghemotoc.ui.story.placeOf

class ReadingPlaceTest {
    private fun reading(chapter: String, percent: Double, next: String? = null) =
        memberPage(library = StoryLibrary(place = ReadingPlaceAnswer(chapter, percent, nextCode = next)))

    /** Where chapter [number] stands. */
    private fun StoryPageContent.placeOfChapter(number: Int): ChapterPlace {
        val rows = chapterListRows(story.chapters, library?.place?.chapterCode, isOpen = true)
        return placeOf(rows.filterIsInstance<ChapterListRow.One>().single { it.chapter.number == number })
    }

    @Test
    fun `the chapter being read says how many minutes are left`() {
        // 1,000 words are five minutes, and two of them are read.
        val page = reading("c-2", 40.0)
        assertEquals(3, page.minutesLeftHere)
        assertEquals(ChapterPlace.READ, page.placeOfChapter(1))
        assertEquals(ChapterPlace.HERE, page.placeOfChapter(2))
        assertEquals(ChapterPlace.AHEAD, page.placeOfChapter(3))
    }

    @Test
    fun `after a finished chapter the next one is the reader's place`() {
        assertEquals(5, reading("c-2", 100.0, next = "c-3").minutesLeftHere)
    }

    @Test
    fun `the newest chapter counts as read at its end`() {
        val page = reading("c-5", 100.0)
        assertNull(page.minutesLeftHere)
        assertEquals(ChapterPlace.READ, page.placeOfChapter(5))
    }

    @Test
    fun `no minutes show before the first chapter or without a word count`() {
        assertNull(memberPage().minutesLeftHere)
        val uncounted = storyPage().withChapter(2) { it.copy(wordCount = null) }
        assertNull(reading("c-2", 40.0).copy(story = uncounted).minutesLeftHere)
    }

    @Test
    fun `a date's day and month stay on one line in every order the languages use`() {
        val day = CalendarDay(2026, 12, 8)
        assertEquals("Tuesday, 8\u00A0December", "Tuesday, 8 December".keepingTogether(day, "December"))
        assertEquals("8.\u00A0Dezember 2026", "8. Dezember 2026".keepingTogether(day, "Dezember"))
        assertEquals("8\u00A0de\u00A0diciembre de 2026", "8 de diciembre de 2026".keepingTogether(day, "diciembre"))
    }
}
