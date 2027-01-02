/*
 * What the story screens show, and what stands in front of a work that asks first (APPS-HUB-2;
 * boards B01, B23 and B25).
 * Who calls it: StoryPageRepository fills it; the story screens draw it.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.story

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.ui.home.ReadingPlaceAnswer

/**
 * The answer of story_library_state().
 *
 * @property shelf the member's shelf, or null when the story is on none.
 * @property place where they stopped, or null before the first chapter.
 * @property thanksSent they already thanked the writer for finishing it.
 */
@Serializable
data class StoryLibrary(
    val shelf: LibraryShelf? = null,
    val place: ReadingPlaceAnswer? = null,
    @SerialName("thanks_sent") val thanksSent: Boolean = false,
)

/** The answer of story_follow_state() and follow_story(). */
@Serializable
data class StoryFollow(
    val following: Boolean = false,
    @SerialName("follower_count") val followerCount: Int = 0,
)

/** The answer of story_like_state() and like_story(). */
@Serializable
data class StoryLike(
    val liked: Boolean = false,
    @SerialName("like_count") val likeCount: Int = 0,
)

/** The answer of story_series_line(): "Book 2 of Under Slănic". */
@Serializable
data class StorySeriesLine(val seriesSlug: String, val seriesName: String, val bookNumber: Int)

/** The question in front of a work for adults. */
enum class GateQuestion {
    /** The reader says they are 18 or over, or accepts the historical-document words. */
    ANSWER,

    /** The law asks for a real age check first. */
    AGE_CHECK,

    /** A visitor has to log in before the age check. */
    LOG_IN,
}

/**
 * A story as one reader sees it.
 *
 * @property library null for a visitor.
 * @property follow null for a visitor.
 * @property like null for a visitor, and when it couldn't be read: the page works without it.
 * @property download what a file of this classic says about it, or null when this reader can't
 *   download the story.
 * @property series the series it is a book of, or null for none, and when it couldn't be read.
 * @property missing the parts of a classic the library doesn't have; none when they couldn't be read.
 * @property hasCopiedNote moderators found parts copied from a published work, and say so to everyone.
 * @property opensInstead the address of the language this reader should see, when it isn't this one.
 * @property gate what to ask before the page can be read, or null when it is open.
 */
data class StoryPageContent(
    val story: StoryPageAnswer,
    val isMember: Boolean,
    val library: StoryLibrary?,
    val follow: StoryFollow?,
    val gate: GateQuestion?,
    val download: ClassicDownloadAnswer? = null,
    val like: StoryLike? = null,
    val series: StorySeriesLine? = null,
    val missing: List<MissingPart> = emptyList(),
    val hasCopiedNote: Boolean = false,
    val opensInstead: String? = null,
)

/**
 * What a visitor answered since the app opened. It is kept in memory only and never sent or
 * saved: which works a person opens can say something about them (GDPR art. 9; HISTDOC-1).
 */
class VisitAnswers {
    /** The visitor said they are 18 or over. */
    var saidAdult: Boolean = false
        private set

    /** The visitor answered the question in front of mature content. */
    var saidMature: Boolean = false
        private set

    /** The visitor accepted the historical-document words. */
    var acceptedHistorical: Boolean = false
        private set

    /** Remembers the answer for this visit. Either question also says 18 or over, as on the website. */
    fun remember(isHistorical: Boolean) {
        saidAdult = true
        if (isHistorical) acceptedHistorical = true else saidMature = true
    }

    companion object {
        /** This visit's answers, shared by every screen until the app closes. */
        val current = VisitAnswers()
    }
}

/**
 * The question in front of [story], or null when this reader may go on. A gate this version of the
 * app doesn't know stays closed.
 */
fun gateFor(story: StoryPageAnswer, isMember: Boolean, visit: VisitAnswers): GateQuestion? {
    val question = when (story.matureGate) {
        null -> return null
        "answer" -> GateQuestion.ANSWER
        "log_in" -> GateQuestion.LOG_IN
        else -> GateQuestion.AGE_CHECK
    }
    if (isMember || question != GateQuestion.ANSWER) return question
    val hasAnswered = if (story.historicalDocument != null) visit.acceptedHistorical else visit.saidMature
    return question.takeUnless { hasAnswered }
}
