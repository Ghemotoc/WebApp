/*
 * How long the chapter in the Continue bar takes, for "2 min left" (S1-E16-48).
 * Who calls it: ContinueBar, through the ContinueReadingKeeper.
 * What it calls next: get_chapter() through StoryRepository, the function the reader opens the chapter
 * with, so the bar and the reader never say different minutes. It changes nothing in the database.
 */
package tech.ghemotoc.ui.continuing

import tech.ghemotoc.data.ChapterReading
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.StoryRepository

/** Reads a chapter's minutes and remembers the last one, so three tabs ask once. */
class ChapterMinutes(calls: DatabaseCalls) {
    private val stories = StoryRepository(calls)

    /** The chapter asked for last, and its minutes. */
    private var last: Pair<Pair<String, String>, Int>? = null

    /** The minutes when they were read before, else null. */
    fun known(storySlug: String, chapterCode: String): Int? =
        last?.takeIf { (chapter, _) -> chapter == storySlug to chapterCode }?.second

    /** The minutes, or null without an answer: the bar works without them and asks again next time. */
    suspend fun read(storySlug: String, chapterCode: String): Int? {
        known(storySlug, chapterCode)?.let { return it }
        val answer = stories.chapter(storySlug, chapterCode) as? DataResult.Success ?: return null
        val chapter = (answer.value as? ChapterReading.Open)?.chapter ?: return null
        last = (storySlug to chapterCode) to chapter.minutesToRead
        return chapter.minutesToRead
    }
}
