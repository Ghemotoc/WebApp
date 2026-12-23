/*
 * What the story page decides from the story and the reader's place in it (APPS-HUB-2; Kotlin
 * port of the website's src/features/library/lib/places.ts and the story page's own rules).
 * Who calls it: StoryScreen, AboutStoryScreen and ContentsScreen.
 * What it calls next: nothing; every function here is plain and tested in StoryRulesTest.
 */
package tech.ghemotoc.ui.story

import kotlin.time.Duration.Companion.days
import kotlin.time.Instant
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.continueTarget

/** How many chapters the story page lists; Contents has the rest (board B01). */
private const val NEWEST_CHAPTERS = 3

/** A chapter says "New" for its first week, as on the website. */
private val NEW_FOR = 7.days

/** The category whose stories have poems instead of chapters. */
private const val POETRY = "poetry"

/** Digits in one group of a long number ("32,400"). */
private const val DIGIT_GROUP = 3

/** What the main button does. */
sealed interface ReadingStep {
    /** The first chapter: nothing is read yet. */
    data class Start(val chapterCode: String) : ReadingStep

    /** The first chapter again: the story is on the Finished shelf. */
    data class ReadAgain(val chapterCode: String) : ReadingStep

    /** Where the reader stopped, or the chapter after it. */
    data class Continue(val target: ContinueTarget) : ReadingStep
}

/** True when the story is a collection of poems. */
val StoryPageAnswer.isPoetry: Boolean get() = categorySlug == POETRY

/** True when the author is a classic one, who has no account to follow or block. */
val StoryPageAnswer.isClassic: Boolean get() = writer.classicAuthor != null

/** The chapters readers can open, in reading order. */
val StoryPageAnswer.publishedChapters: List<StoryPageChapterAnswer>
    get() = chapters.filter { it.status == StoryPageChapterAnswer.Status.PUBLISHED }

/** The last chapters of the story, newest first. */
val StoryPageAnswer.newestChapters: List<StoryPageChapterAnswer>
    get() = publishedChapters.takeLast(NEWEST_CHAPTERS).reversed()

/** The words in the published chapters, or null when one of them has no count yet. */
val StoryPageAnswer.totalWords: Int?
    get() {
        val counts = publishedChapters.map { it.wordCount ?: return null }
        return counts.sum().takeIf { it > 0 }
    }

/** The main button's step, or null when there is no chapter to read. */
fun readingStep(story: StoryPageAnswer, library: StoryLibrary?): ReadingStep? {
    val first = story.publishedChapters.firstOrNull() ?: return null
    return when {
        library?.shelf == LibraryShelf.FINISHED -> ReadingStep.ReadAgain(first.code)
        library?.place != null -> ReadingStep.Continue(continueTarget(library.place))
        else -> ReadingStep.Start(first.code)
    }
}

/** Following brings news of chapters to come, so a finished story and a classic have no Follow. */
fun canFollowStory(content: StoryPageContent): Boolean {
    val story = content.story
    val isOngoing = story.completionStatus == StoryPageAnswer.CompletionStatus.ONGOING
    return content.isMember && story.isPublic && isOngoing && !story.isClassic
}

/** A member can block the writer of someone else's story; a classic's author has no account. */
fun canBlockWriter(content: StoryPageContent): Boolean =
    content.isMember && !content.story.isOwner && !content.story.isClassic

/** Whether a chapter came out in the week before [now]. */
fun isNewChapter(chapter: StoryPageChapterAnswer, now: Instant): Boolean {
    val published = chapter.publishedAt?.let { Instant.parseOrNull(it) } ?: return false
    return now - published in 0.days..NEW_FOR
}

/**
 * The year a work first came out: for a classic only the year staff confirmed, never the day it
 * was added here; otherwise the year of the first published chapter.
 */
fun firstPublishedYear(story: StoryPageAnswer): Int? {
    val classicAuthor = story.writer.classicAuthor
    if (classicAuthor != null) return classicAuthor.firstPublishedYear
    return story.firstPublishedAt?.substringBefore('-')?.toIntOrNull()
}

/** "32,400" in English and "32.400" in Romanian. */
fun groupedNumber(number: Int, interfaceLanguage: String): String {
    val separator = if (interfaceLanguage == "ro") "." else ","
    return number.toString().reversed().chunked(DIGIT_GROUP).joinToString(separator).reversed()
}
