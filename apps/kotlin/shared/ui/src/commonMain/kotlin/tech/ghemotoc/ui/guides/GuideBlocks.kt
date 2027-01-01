/*
 * The blocks inside a guide's steps, as the website keeps them (S1-E16-45; the website's
 * src/schemas/guideBlocks.ts, S1-E11-125).
 * Who calls it: GuideBlockWords, which turns them into words; GuideAnswers for the exercise's parts.
 * What it calls next: nothing.
 *
 * Everything here is read piece by piece. A block of a later version of the website is left out and
 * the guide still opens.
 */
package tech.ghemotoc.ui.guides

import kotlinx.serialization.DeserializationStrategy
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement

/** A point of a line in time. @property standsOut true for the one the step is about. */
@Serializable
data class GuideTimePoint(val title: String? = null, val line: String = "", val standsOut: Boolean = false)

/** Words of a scene and what the guide says about them. */
@Serializable
data class GuidePhraseNote(val phrase: String = "", val note: String = "")

/** A note on a spot of a picture. */
@Serializable
data class GuidePictureNote(val title: String = "", val note: String = "", val source: String? = null)

/**
 * One of the scenes beside each other.
 *
 * @property lineBefore what stands over the scene.
 * @property crossedOutLine the line the scene replaces.
 * @property source where a quoted scene is from.
 */
@Serializable
data class GuideScene(
    val title: String = "",
    val lineBefore: String? = null,
    val crossedOutLine: String? = null,
    val scene: String = "",
    val source: String? = null,
    val timePoints: List<GuideTimePoint>? = null,
    val marks: List<GuidePhraseNote>? = null,
)

/** A row of a filled-in card. @property chapter where in the story it happens. */
@Serializable
data class GuideCardRow(val label: String = "", val text: String = "", val chapter: String? = null)

/** A block of a step; its `type` says which. */
@Serializable
sealed interface GuideBlock {
    /** The paragraph it stands after: 0 before the text, null after the last one. */
    val afterParagraph: Int?

    /** A picture; the app shows its words only. */
    @Serializable
    @SerialName("pictureWithMarks")
    data class Picture(
        override val afterParagraph: Int? = null,
        val altText: String = "",
        val caption: String = "",
        val marks: List<GuidePictureNote>? = null,
    ) : GuideBlock

    /** Scenes to compare. */
    @Serializable
    @SerialName("scenes")
    data class Scenes(
        override val afterParagraph: Int? = null,
        val question: String? = null,
        val cards: List<GuideScene> = emptyList(),
    ) : GuideBlock

    /** One scene with notes on its words. */
    @Serializable
    @SerialName("markedScene")
    data class MarkedScene(
        override val afterParagraph: Int? = null,
        val scene: String = "",
        val marks: List<GuidePhraseNote> = emptyList(),
    ) : GuideBlock

    /** A card with its rows filled in. */
    @Serializable
    @SerialName("filledCard")
    data class FilledCard(
        override val afterParagraph: Int? = null,
        val name: String = "",
        val line: String? = null,
        val rows: List<GuideCardRow> = emptyList(),
    ) : GuideBlock

    /** What happens when. */
    @Serializable
    @SerialName("lineInTime")
    data class LineInTime(
        override val afterParagraph: Int? = null,
        val timePoints: List<GuideTimePoint> = emptyList(),
    ) : GuideBlock

    /** Questions to go through. */
    @Serializable
    @SerialName("checklist")
    data class Checklist(override val afterParagraph: Int? = null, val questions: List<String> = emptyList()) : GuideBlock
}

/** Skips the fields the app doesn't use, such as a picture's file. */
private val lenient = Json { ignoreUnknownKeys = true }

/** The blocks of this step that the app can read, in the team's order. */
val GuideStep.readableBlocks: List<GuideBlock>
    get() = (blocks as? JsonArray).orEmpty().mapNotNull { it.readAs(GuideBlock.serializer()) }

/** These words, or null when there are none. */
internal fun JsonElement?.words(): String? = this?.readAs(String.serializer())?.takeIf(String::isNotBlank)

/** This list of texts, empty when it can't be read. */
internal fun JsonElement?.texts(): List<String> = this?.readAs(ListSerializer(String.serializer())).orEmpty()

/** This line in time, empty when it can't be read. */
internal fun JsonElement?.timePoints(): List<GuideTimePoint> =
    this?.readAs(ListSerializer(GuideTimePoint.serializer())).orEmpty()

/** This piece in the shape the app knows, or null. A SerializationException is an IllegalArgumentException. */
private fun <T> JsonElement.readAs(shape: DeserializationStrategy<T>): T? = try {
    lenient.decodeFromJsonElement(shape, this)
} catch (_: IllegalArgumentException) {
    null
}
