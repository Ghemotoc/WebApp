/*
 * What the database answers about spaces (S1-E16-24; the website's src/features/spaces/api/).
 * Who calls it: SpaceRepository reads them; the spaces' screens draw them.
 * What it calls next: nothing. SpaceRulesTest covers the functions here.
 */
package tech.ghemotoc.ui.spaces

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.api.PictureStateAnswer
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.forums.ForumPerson

/** Who a space is for. */
@Serializable
enum class SpaceAgeGroup {
    @SerialName("16_plus")
    From16,

    @SerialName("under_16")
    Under16,
}

/**
 * What this reader is in the space and may do there.
 *
 * @property membership owner, moderator, member, pending or null.
 * @property powers what a moderator, or the owner, may look after: "members" among them.
 */
@Serializable
data class SpaceViewer(
    val membership: String? = null,
    @SerialName("can_read") val canRead: Boolean = false,
    @SerialName("can_join") val canJoin: Boolean = false,
    @SerialName("can_post") val canPost: Boolean = false,
    @SerialName("waits_for_account") val waitsForAccount: Boolean = false,
    @SerialName("is_blocked") val isBlocked: Boolean = false,
    val powers: List<String> = emptyList(),
) {
    /** True for someone who belongs to the space, whatever they do in it. */
    val isIn: Boolean get() = membership == OWNER || membership == "moderator" || membership == "member"

    /** True for the one who made it: they can't leave. */
    val isOwner: Boolean get() = membership == OWNER

    /** True for who may see the list of members, as on the website. */
    val seesMembers: Boolean get() = "members" in powers

    /** True while a request to join waits for the owner. */
    val isWaiting: Boolean get() = membership == "pending"
}

private const val OWNER = "owner"

/**
 * One space.
 *
 * @property rules one rule a line, as the owner wrote them.
 * @property banner the name of its banner color, which its tile takes (S1-E16-74).
 * @property icon the name of its icon (S1-E20-28).
 * @property logoPicture its logo, which takes the icon's place once it passed its check.
 */
@Serializable
data class SpaceAnswer(
    val id: String,
    val slug: String,
    val name: String,
    @SerialName("forum_slug") val forumSlug: String,
    val description: String? = null,
    val rules: String? = null,
    @SerialName("age_group") val ageGroup: SpaceAgeGroup? = null,
    val joining: String = "open",
    val kind: String = "open",
    @SerialName("is_locked") val isLocked: Boolean = false,
    val owner: ForumPerson? = null,
    val banner: String = "plum",
    val icon: String? = null,
    @SerialName("logo_picture") val logoPicture: PictureStateAnswer? = null,
    @SerialName("member_count") val memberCount: Int = 0,
    val viewer: SpaceViewer = SpaceViewer(),
) {
    /** True when the owner decides who joins. */
    val asksOwner: Boolean get() = joining == "approve"

    /** True for a class: its pupils join with a code from the teacher, and nobody else sees it. */
    val isClass: Boolean get() = kind == "class"

    /** The pupils of a class; the teacher is counted among the members too. */
    val pupilCount: Int get() = (memberCount - 1).coerceAtLeast(0)
}

/** A page of spaces. */
@Serializable
data class SpaceListAnswer(val spaces: List<SpaceAnswer> = emptyList(), val total: Int = 0)

/** One person in the list of members. @property role owner, moderator or member. */
@Serializable
data class SpaceMemberAnswer(
    val person: ForumPerson? = null,
    val role: String = "member",
    @SerialName("joined_at") val joinedAt: String? = null,
)

/** Someone who helps run the space. */
@Serializable
data class SpaceModeratorAnswer(val person: ForumPerson)

/** What stands in the place of the ways to post, for a reader who isn't in the space. */
enum class SpaceEntry {
    /** They are in: nothing stands there. */
    None,

    /** Join space. */
    Join,

    /** The request waits for the owner, and can be taken back. */
    Waiting,

    /** Another age group: they read, and nobody offers what would be refused. */
    OtherAgeGroup,

    /** The space blocked them. */
    Blocked,

    /** A visitor, who needs an account first. */
    LogIn,
}

/** The way in for this reader. The database decided; this only picks the words. */
fun spaceEntry(space: SpaceAnswer, isMember: Boolean): SpaceEntry = when {
    !isMember -> SpaceEntry.LogIn
    space.viewer.isIn -> SpaceEntry.None
    space.viewer.isWaiting -> SpaceEntry.Waiting
    space.viewer.isBlocked -> SpaceEntry.Blocked
    space.viewer.canJoin -> SpaceEntry.Join
    else -> SpaceEntry.OtherAgeGroup
}

/** The rules one by one, without the numbers or dashes the owner may have typed in front. */
fun rulesOf(space: SpaceAnswer): List<String> =
    space.rules.orEmpty().lines().map { it.trim().replace(TYPED_NUMBER, "") }.filter { it.isNotEmpty() }

/** "1. ", "2) " or "- " at the start of a rule. */
private val TYPED_NUMBER = Regex("^(\\d{1,2}[.)]|[-*•])\\s+")
