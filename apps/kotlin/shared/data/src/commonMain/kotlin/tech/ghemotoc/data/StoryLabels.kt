/*
 * A story's rating and labels, and what is still missing before it can be saved (S1-E16-35; stories
 * S1-E3-06 and ADULT-18a on the website, src/schemas/story.ts).
 * Who calls it: step 5 of a new story, and the rating, label and AI rows of Story settings.
 * What it calls next: nothing. check_story_labels() in the database holds the same rules.
 */
package tech.ghemotoc.data

import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.encodeToJsonElement
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.AiDisclosure
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.core.database.StoryRatingReason

/** The longest note about what a story holds. */
const val LONGEST_CONTENT_NOTE: Int = 300

/**
 * The labels.
 *
 * @property rating null until the writer picks one: nothing is chosen for them.
 * @property reasons why it isn't for everyone.
 * @property hasAbuse the story deals with abuse or coercion; it then needs a note and a higher rating.
 * @property ai null until the writer answers.
 */
data class StoryLabels(
    val rating: StoryRating? = null,
    val reasons: Set<StoryRatingReason> = emptySet(),
    val isFanFiction: Boolean = false,
    val isParody: Boolean = false,
    val hasAbuse: Boolean = false,
    val contentNote: String = "",
    val ai: AiDisclosure? = null,
) {
    /**
     * The same labels with another rating. An adult story starts on sexual content, the usual
     * reason, and a story for everyone has no reasons.
     */
    fun rated(wanted: StoryRating): StoryLabels = copy(
        rating = wanted,
        reasons = when {
            !wanted.needsReasons -> emptySet()
            wanted == StoryRating.V18_PLUS && reasons.isEmpty() -> setOf(StoryRatingReason.SEXUAL_CONTENT)
            else -> reasons
        },
    )

    /** The labels with [reason] on or off. */
    fun toggled(reason: StoryRatingReason): StoryLabels =
        copy(reasons = if (reason in reasons) reasons - reason else reasons + reason)

    /** What the writer still has to answer, in the order of the page. */
    fun missing(): Set<MissingLabel> = buildSet {
        if (rating == null) add(MissingLabel.Rating)
        if (rating?.needsReasons == true && reasons.isEmpty()) add(MissingLabel.Reasons)
        if (hasAbuse && rating?.needsReasons != true) add(MissingLabel.HigherRating)
        if (hasAbuse && contentNote.isBlank()) add(MissingLabel.ContentNote)
        if (ai == null) add(MissingLabel.Ai)
    }

    /** The labels as the database takes them. */
    internal fun toJson(): JsonObject = buildJsonObject {
        put("rating", rating?.let { DataJson.encodeToJsonElement(StoryRating.serializer(), it) } ?: JsonNull)
        put("is_fan_fiction", isFanFiction)
        put("is_parody", isParody)
        put("deals_with_abuse_or_coercion", hasAbuse)
        put("content_note", contentNote.trim())
        put("ai_disclosure", ai?.let { DataJson.encodeToJsonElement(AiDisclosure.serializer(), it) } ?: JsonNull)
        put("rating_reasons", DataJson.encodeToJsonElement(reasons.toList()))
    }
}

/** What a writer still has to answer about a story. */
enum class MissingLabel { Rating, Reasons, HigherRating, ContentNote, Ai }

/** True for the two ratings that ask why. */
val StoryRating.needsReasons: Boolean get() = this == StoryRating.V16_PLUS || this == StoryRating.V18_PLUS

/**
 * The ratings a writer of this age may give (Robert, 22 Dec 2026): only an adult can rate a story
 * Adult. An unknown age counts as under 18; the database decides.
 */
fun ratingsFor(age: AgeBand): List<StoryRating> = when (age) {
    AgeBand.V18_PLUS -> listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS, StoryRating.V18_PLUS)
    AgeBand.V16_TO_17, AgeBand.UNKNOWN -> listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS)
    AgeBand.UNDER_13, AgeBand.V13_TO_15 -> listOf(StoryRating.ALL_AGES)
}
