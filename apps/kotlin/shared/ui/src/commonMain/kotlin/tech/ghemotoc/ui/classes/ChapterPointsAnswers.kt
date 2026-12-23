/*
 * What the database answers about the points of one chapter in a class (S1-E16-25; the website's
 * src/features/class-points/).
 * Who calls it: ClassRepository reads them; ChapterPointsBox and the points windows draw them.
 * What it calls next: nothing. ClassRulesTest covers the functions here.
 *
 * Nobody ever learns who gave points: the answer has no names, so the app has none to show.
 */
package tech.ghemotoc.ui.classes

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull

/** What a classmate can still give. @property given what they gave this week; @property noteMax letters in a note. */
@Serializable
data class GivingAnswer(
    val budget: Int = 0,
    val left: Int = 0,
    val cap: Int = 0,
    val given: Int = 0,
    val note: String? = null,
    @SerialName("note_max") val noteMax: Int = 0,
    @SerialName("can_give") val canGive: Boolean = false,
)

/** A classmate's note, without a name. */
@Serializable
data class PointNote(val id: String, val note: String)

/** What the chapter got from classmates. @property notes a list for the writer, a number for the teacher. */
@Serializable
data class ReceivedAnswer(val total: Int = 0, val notes: JsonElement? = null) {
    /** The notes themselves; empty for the teacher, who only sees how many there are. */
    val noteList: List<PointNote>
        get() = (notes as? JsonArray).orEmpty().mapNotNull { note ->
            val fields = note as? JsonObject ?: return@mapNotNull null
            val id = (fields["id"] as? JsonPrimitive)?.contentOrNull
            val words = (fields["note"] as? JsonPrimitive)?.contentOrNull
            if (id == null || words == null) null else PointNote(id, words)
        }
}

/** What the teacher gave. */
@Serializable
data class TeacherPoints(val id: String, val points: Int = 0, val note: String? = null)

/** What this reader is to the chapter. */
@Serializable
enum class PointsRole {
    @SerialName("classmate")
    Classmate,

    @SerialName("writer")
    Writer,

    @SerialName("teacher")
    Teacher,
}

/** The points of a chapter, as far as this reader may see them. What isn't theirs to know is null. */
@Serializable
data class ChapterPointsAnswer(
    val role: PointsRole,
    val giving: GivingAnswer? = null,
    val received: ReceivedAnswer? = null,
    val teacher: TeacherPoints? = null,
    @SerialName("teacher_max") val teacherMax: Int? = null,
    @SerialName("teacher_locked") val isTeacherLocked: Boolean? = null,
    @SerialName("notes_on") val areNotesOn: Boolean? = null,
    @SerialName("note_max") val noteMax: Int? = null,
    @SerialName("is_locked") val isLocked: Boolean? = null,
) {
    /** True while the teacher can still change their points: neither the class nor its results are closed. */
    val canTeacherChange: Boolean get() = isTeacherLocked != true && isLocked != true
}

/** Whether the chapter's end shows a button for points. */
fun ChapterPointsAnswer.hasButton(): Boolean = when (role) {
    PointsRole.Classmate -> giving?.canGive == true
    // Nothing came yet: a window of zeros would only disappoint.
    PointsRole.Writer -> (received?.total ?: 0) > 0 || teacher != null
    PointsRole.Teacher -> canTeacherChange || teacher != null
}

/**
 * The most this classmate can give the chapter: never more than one chapter takes, nor than they
 * have left. What they gave it already counts as left, because saving again replaces it.
 */
fun mostToGive(giving: GivingAnswer): Int = minOf(giving.cap, giving.left + giving.given).coerceAtLeast(0)

/** What is left for the rest of the week with [picked] points on this chapter. */
fun leftAfter(giving: GivingAnswer, picked: Int): Int = (giving.left + giving.given - picked).coerceAtLeast(0)
