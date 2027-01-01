/*
 * What Home shows (APPS-HUB-1; boards A01 signed in and X06 signed out).
 * Who calls it: HomeRepository builds it, HomeScreen draws it.
 * What it calls next: the story card's shape in ui/stories.
 */
package tech.ghemotoc.ui.home

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.StoryShelfContent

/** From this share a chapter counts as read (the website's finished rule, NEWLOOK-6). */
private const val FINISHED_PERCENT = 95

/** The answer of my_discover_cards(); the draft card stays on Write. */
@Serializable
data class DiscoverCardsAnswer(
    @SerialName("continue_reading") val continueReading: ContinueReadingAnswer? = null,
)

/** The latest unfinished story and the reader's place in it. */
@Serializable
data class ContinueReadingAnswer(val story: StoryCardAnswer, val place: ReadingPlaceAnswer)

/**
 * Where the reader stopped.
 *
 * @property chapterCode the chapter's address, for AppRoute.Chapter.
 * @property percent how much of that chapter is read, 0 to 100.
 * @property nextCode the chapter after it, or null when this is the newest one.
 */
@Serializable
data class ReadingPlaceAnswer(
    @SerialName("chapter_code") val chapterCode: String,
    val percent: Double = 0.0,
    val kind: String = NUMBERED_CHAPTER,
    @SerialName("kind_number") val kindNumber: Int? = null,
    @SerialName("next_code") val nextCode: String? = null,
    @SerialName("next_kind") val nextKind: String? = null,
    @SerialName("next_kind_number") val nextKindNumber: Int? = null,
)

/**
 * The chapter Continue reading opens.
 *
 * @property kindNumber the chapter's number, or null for a named part such as a prologue.
 * @property percentRead how much of it is read, or null when it isn't started.
 */
data class ContinueTarget(
    val chapterCode: String,
    val kind: String,
    val kindNumber: Int?,
    val percentRead: Int?,
)

/** The next chapter once this one is read and another is out; otherwise the same chapter. */
fun continueTarget(place: ReadingPlaceAnswer): ContinueTarget {
    if (place.percent >= FINISHED_PERCENT && place.nextCode != null) {
        val nextKind = place.nextKind ?: NUMBERED_CHAPTER
        return ContinueTarget(place.nextCode, nextKind, place.nextKindNumber, percentRead = null)
    }
    // Under one per cent says nothing useful, so the card leaves it out.
    val percent = place.percent.toInt().coerceIn(0, 100)
    return ContinueTarget(place.chapterCode, place.kind, place.kindNumber, percent.takeIf { it > 0 })
}

/** Home for one reader. */
sealed interface HomeContent {
    /**
     * A signed-in member (A01).
     *
     * @property newChapters stories of followed writers, newest chapter first.
     * @property shelves only while [newChapters] is empty, so a new member finds something to
     *   read; null otherwise.
     * @property hasTips true for the first two weeks, until the member hides the tips.
     * @property becauseYouRead suggestions from a finished story, or null.
     * @property notice the one box at the top: new terms, or else the step that stands before writing.
     */
    data class Member(
        val continueReading: ContinueReadingAnswer?,
        val newChapters: List<StoryCardAnswer>,
        val shelves: HomeShelves?,
        val hasTips: Boolean = false,
        val notice: HomeNotice? = null,
        val becauseYouRead: BecauseYouRead? = null,
    ) : HomeContent

    /** Someone looking around before joining (X06). @property passage null when none could be read. */
    data class Visitor(val passage: PassageAnswer?, val shelves: HomeShelves) : HomeContent
}

/** The two shelves for a reader who follows nobody yet. */
data class HomeShelves(val trending: StoryShelfContent, val completed: StoryShelfContent)
